import Cocoa

final class Playback {
  var onTrack: (([String: Any]) -> Void)?
  var onArtwork: ((Int, Data) -> Void)?
  var panelVisible = false
  private var coverKey: CoverKey?
  private var coverID = 0
  private var coverAttempts = 0
  private static let maxAttempts = 3
  var onPlayer: ((MusicPlayer?) -> Void)?
  private var selection = PlayerSelection()
  private var candidates: [MusicPlayer] = []
  private var audioPlayer: MusicPlayer? {
    didSet { if oldValue != audioPlayer { onPlayer?(audioPlayer) } }
  }

  func configure(_ value: String?) {
    let player = MusicPlayer(rawValue: value ?? "")
    guard selection.preferred != player else { return }
    stop()
    selection = PlayerSelection(preferred: player)
    onTrack?(["status": "正在连接播放器"])
    refresh()
  }

  private var stream: Process?
  private var poll: Process?
  private var partial = Data()
  private var revision = 0
  private var misses = 0
  private var hasTrack = false
  private var pollStarted = Date.distantPast
  private var retry: DispatchWorkItem?
  private let executable = Bundle.main.resourceURL!.appendingPathComponent("Media/bin/media-control")

  private func process(_ arguments: [String], pipe: Pipe, artwork: Bool = false) -> Process {
    let process = Process()
    process.executableURL = executable
    process.arguments = arguments + ["--micros"] + (artwork ? [] : ["--no-artwork"])
    process.standardOutput = pipe
    process.standardError = FileHandle.nullDevice
    return process
  }

  // Transport commands are system-wide. Never send one to a different player.
  enum Transport: String {
    case previousTrack, nextTrack, togglePlayback

    var command: String {
      switch self {
      case .previousTrack: return "previous-track"
      case .nextTrack: return "next-track"
      case .togglePlayback: return "toggle-play-pause"
      }
    }
  }

  func control(_ player: MusicPlayer, action: Transport, completion: @escaping (Bool) -> Void) {
    guard selection.active == player else { completion(false); return }
    let pipe = Pipe()
    let query = process(["get"], pipe: pipe)
    do { try query.run() } catch { completion(false); return }
    DispatchQueue.global(qos: .userInitiated).async {
      let data = pipe.fileHandleForReading.readDataToEndOfFile()
      let current = self.items(from: data)?.first.flatMap(MusicPlayer.identify)
      DispatchQueue.main.async {
        guard current == player, self.selection.active == player else {
          completion(false)
          return
        }
        let command = Process()
        command.executableURL = self.executable
        command.arguments = [action.command]
        command.standardOutput = FileHandle.nullDevice
        command.standardError = FileHandle.nullDevice
        command.terminationHandler = { task in
          DispatchQueue.main.async {
            completion(task.terminationStatus == 0)
            self.refresh()
          }
        }
        do { try command.run() } catch { completion(false) }
      }
    }
  }

  private func acceptsMiss(for target: MusicPlayer) -> Bool {
    guard let active = selection.active else { return true }
    return active == target
  }

  private func shouldFetchCover(for player: MusicPlayer) -> Bool {
    guard panelVisible else { return false }
    guard coverAttempts < Self.maxAttempts else { return false }
    guard let coverKey else { return true }
    return coverKey.player == player
  }

  private func publish(_ track: [String: Any], target: MusicPlayer? = nil) {
    let playing = track["playing"] as? Bool ?? false
    guard let player = MusicPlayer.identify(track) ?? target else { return }
    if let target, target != player { return }
    guard candidates.contains(player) || player.running else { return }
    guard let title = track["title"] as? String, !title.isEmpty else { return }
    guard selection.accept(player, playing: playing, foreground: target == nil) else { return }
    audioPlayer = player
    revision += 1
    misses = 0
    let next = CoverKey(player, track)
    if coverKey?.merge(next) != true {
      coverKey = next
      coverID += 1
      coverAttempts = 0
    }
    hasTrack = true
    retry?.cancel()
    retry = nil
    let rate = playing ? (track["playbackRate"] as? Double ?? 1) : 0
    let now = Date().timeIntervalSince1970
    let stamp = (track["timestampEpochMicros"] as? Double).map { $0 / 1e6 } ?? now
    let elapsed = (track["elapsedTimeMicros"] as? Double ?? 0) / 1e6
    let duration = (track["durationMicros"] as? Double ?? 0) / 1e6
    let position = max(0, elapsed + max(0, now - stamp) * rate)
    onTrack?(["coverID": coverID, "player": player.rawValue, "title": title, "artist": track["artist"] as? String ?? "",
              "album": coverKey?.album ?? "", "duration": duration, "rate": rate,
              "position": duration > 0 ? min(duration, position) : position])
  }

  private func scheduleRetry() {
    retry?.cancel()
    let work = DispatchWorkItem { [weak self] in self?.refresh() }
    retry = work
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: work)
  }

  // Song changes can briefly clear MediaRemote. Keep the last track until
  // several empty reads confirm that the player is actually idle.
  private func noteMiss(_ status: String) {
    misses += 1
    if hasTrack && misses < 4 {
      scheduleRetry()
      return
    }
    coverKey = nil
    coverAttempts = 0
    hasTrack = false
    clearActive()
    onTrack?(["status": status])
  }

  private func items(from data: Data) -> [[String: Any]]? {
    guard let object = try? JSONSerialization.jsonObject(with: data) else { return nil }
    if let array = object as? [[String: Any]] { return array }
    if let item = object as? [String: Any] { return [item] }
    return nil
  }

  private func listen() {
    let pipe = Pipe()
    let task = process(["stream", "--no-diff", "--debounce=0"], pipe: pipe)
    stream = task
    partial.removeAll()
    pipe.fileHandleForReading.readabilityHandler = { [weak self, weak task] handle in
      let data = handle.availableData
      if data.isEmpty { handle.readabilityHandler = nil }
      DispatchQueue.main.async {
        guard let self, let task, self.stream === task else { return }
        if data.isEmpty { self.stream = nil; return }
        self.partial.append(data)
        while let end = self.partial.firstIndex(of: 10) {
          let line = self.partial[..<end]
          self.partial.removeSubrange(...end)
          if let json = try? JSONSerialization.jsonObject(with: line) as? [String: Any],
             let payload = json["payload"] as? [String: Any] {
            self.publish(payload)
          }
        }
      }
    }
    do { try task.run() } catch {
      pipe.fileHandleForReading.readabilityHandler = nil
      stream = nil
    }
  }

  private func clearActive() {
    guard selection.active != nil else { return }
    selection = PlayerSelection(preferred: selection.preferred)
    audioPlayer = candidates.count == 1 ? candidates.first : nil
  }

  // Bound background work to one query per tick even with several apps open.
  func refresh() {
    candidates = (selection.preferred.map { [$0] } ?? MusicPlayer.allCases).filter(\.running)
    if let active = selection.active, !candidates.contains(active) {
      stop()
      onTrack?(["status": "等待播放"])
    }
    guard !candidates.isEmpty else {
      stop()
      onTrack?(["status": selection.preferred.map { "请打开\($0.name)" } ?? "请打开音乐播放器"])
      return
    }
    // A single running client can output audio before it publishes metadata.
    audioPlayer = selection.active ?? (candidates.count == 1 ? candidates.first : nil)
    if stream == nil { listen() }
    if let poll {
      if poll.isRunning {
        if Date().timeIntervalSince(pollStarted) < 2.5 { return }
        poll.terminate()
      }
      self.poll = nil
    }
    guard let target = selection.nextPoll(candidates) else { return }
    let initial = revision
    let pipe = Pipe()
    // Reuse the regular poll, with bounded retries for late artwork.
    let fetchCover = shouldFetchCover(for: target)
    let task = process(["get", "--bundle-id=\(target.rawValue)"], pipe: pipe, artwork: fetchCover)
    poll = task
    pollStarted = Date()
    do { try task.run() } catch {
      poll = nil
      onTrack?(["status": "播放适配器不可用"])
      return
    }
    DispatchQueue.global(qos: .utility).async { [weak self] in
      let data = pipe.fileHandleForReading.readDataToEndOfFile()
      let results = self?.items(from: data)
      let valid = results?.filter {
        ($0["title"] as? String)?.isEmpty == false && (MusicPlayer.identify($0) ?? target) == target
      }
      var match = valid?.first(where: { $0["playing"] as? Bool == true }) ?? valid?.first
      let encoded = match?.removeValue(forKey: "artworkData") as? String
      let cover = fetchCover ? thumbnail(encoded) : nil
      let item = match
      DispatchQueue.main.async { [weak self] in
        guard let self, self.poll === task else { return }
        self.poll = nil
        if let item {
          if initial == self.revision { self.publish(item, target: target) }
          guard fetchCover, self.panelVisible, self.coverKey?.matches(CoverKey(target, item)) == true else { return }
          self.coverAttempts += 1
          if let cover {
            self.coverAttempts = Self.maxAttempts
            self.onArtwork?(self.coverID, cover)
          }
        } else if initial == self.revision, self.acceptsMiss(for: target) {
          self.noteMiss(results == nil ? "无法获取媒体信息" : "请播放一首歌")
        }
      }
    }
  }

  func stop() {
    selection = PlayerSelection(preferred: selection.preferred)
    audioPlayer = nil
    retry?.cancel()
    retry = nil
    misses = 0
    coverKey = nil
    coverAttempts = 0
    hasTrack = false
    for task in [stream, poll].compactMap({ $0 }) where task.isRunning { task.terminate() }
    stream = nil
    poll = nil
  }

  deinit { stop() }
}
