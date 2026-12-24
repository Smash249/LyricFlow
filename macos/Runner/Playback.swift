import Cocoa
import ImageIO

private struct CoverKey: Equatable {
  let player: MusicPlayer
  let fields: [String?]

  init(_ player: MusicPlayer, _ track: [String: Any]) {
    self.player = player
    fields = ["title", "artist", "album", "contentItemIdentifier"].map { track[$0] as? String }
  }
}

// Use ImageIO downsampling off the main thread. Never send full artwork to Flutter.
private func thumbnail(_ encoded: String?) -> Data? {
  guard let encoded, encoded.utf8.count <= 16 * 1024 * 1024,
        let bytes = Data(base64Encoded: encoded),
        let source = CGImageSourceCreateWithData(bytes as CFData, nil) else { return nil }
  let options: [CFString: Any] = [
    kCGImageSourceCreateThumbnailFromImageAlways: true,
    kCGImageSourceCreateThumbnailWithTransform: true,
    kCGImageSourceThumbnailMaxPixelSize: 96
  ]
  guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    else { return nil }
  let output = NSMutableData()
  guard let dest = CGImageDestinationCreateWithData(output, "public.png" as CFString, 1, nil)
    else { return nil }
  CGImageDestinationAddImage(dest, image, nil)
  return CGImageDestinationFinalize(dest) ? output as Data : nil
}

final class Playback {
  var onTrack: (([String: Any]) -> Void)?
  var onArtwork: ((Int, Data) -> Void)?
  var panelVisible = false
  private var coverKey: CoverKey? {
    didSet {
      if coverKey != oldValue {
        coverID += 1
        coverAttempts = 0
      }
    }
  }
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
  private var lastItem: [String: Any]?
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

  private func publish(_ track: [String: Any], target: MusicPlayer? = nil) {
    let playing = track["playing"] as? Bool ?? false
    guard let player = MusicPlayer.identify(track) ?? target,
          target == nil || target == player, candidates.contains(player) || player.running,
          let title = track["title"] as? String, !title.isEmpty,
          selection.accept(player, playing: playing, foreground: target == nil) else { return }
    audioPlayer = player
    revision += 1
    misses = 0
    coverKey = CoverKey(player, track)
    lastItem = track
    retry?.cancel()
    retry = nil
    let rate = playing ? (track["playbackRate"] as? Double ?? 1) : 0
    let now = Date().timeIntervalSince1970
    let stamp = (track["timestampEpochMicros"] as? Double).map { $0 / 1e6 } ?? now
    let elapsed = (track["elapsedTimeMicros"] as? Double ?? 0) / 1e6
    let duration = (track["durationMicros"] as? Double ?? 0) / 1e6
    let position = max(0, elapsed + max(0, now - stamp) * rate)
    onTrack?(["coverID": coverID, "player": player.rawValue, "title": title, "artist": track["artist"] as? String ?? "",
              "duration": duration, "rate": rate,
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
    if lastItem != nil && misses < 4 {
      scheduleRetry()
      return
    }
    coverKey = nil
    lastItem = nil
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
    let fetchCover = panelVisible && coverAttempts < Self.maxAttempts &&
      (coverKey == nil || coverKey?.player == target)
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
          guard fetchCover, self.panelVisible, self.coverKey == CoverKey(target, item) else { return }
          self.coverAttempts += 1
          if let cover {
            self.coverAttempts = Self.maxAttempts
            self.onArtwork?(self.coverID, cover)
          }
        } else if initial == self.revision && (self.selection.active == target || self.selection.active == nil) {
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
    lastItem = nil
    for task in [stream, poll].compactMap({ $0 }) where task.isRunning { task.terminate() }
    stream = nil
    poll = nil
  }

  deinit { stop() }
}
