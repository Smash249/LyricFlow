import Cocoa

enum MusicPlayer: String, CaseIterable {
  case netease = "com.netease.163music"
  case qq = "com.tencent.QQMusicMac"
  case spotify = "com.spotify.client"
  case apple = "com.apple.Music"

  var name: String {
    switch self {
    case .netease: return "网易云音乐"
    case .qq: return "QQ 音乐"
    case .spotify: return "Spotify"
    case .apple: return "Apple Music"
    }
  }

  var running: Bool {
    !NSRunningApplication.runningApplications(withBundleIdentifier: rawValue).isEmpty
  }

  var icon: Data? {
    let workspace = NSWorkspace.shared
    guard let url = workspace.urlForApplication(withBundleIdentifier: rawValue),
          let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 40, pixelsHigh: 40,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0),
          let context = NSGraphicsContext(bitmapImageRep: bitmap) else { return nil }
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context
    workspace.icon(forFile: url.path).draw(in: NSRect(x: 0, y: 0, width: 40, height: 40))
    NSGraphicsContext.restoreGraphicsState()
    return bitmap.representation(using: .png, properties: [:])
  }

  static func identify(_ item: [String: Any]) -> Self? {
    for key in ["parentApplicationBundleIdentifier", "bundleIdentifier"] {
      if let id = item[key] as? String, let player = Self(rawValue: id) { return player }
    }
    return nil
  }
}

// A stream event follows the system's foreground player. A targeted poll is
// only a fallback and must never displace another actively playing app.
struct PlayerSelection {
  var preferred: MusicPlayer?
  private(set) var active: MusicPlayer?
  private(set) var playing = false
  private var cursor = 0

  init(preferred: MusicPlayer? = nil) {
    self.preferred = preferred
  }

  mutating func accept(_ player: MusicPlayer, playing: Bool, foreground: Bool) -> Bool {
    guard preferred == nil || preferred == player else { return false }
    if let active, active != player {
      guard playing else { return false }
      if self.playing && !foreground { return false }
    }
    active = player
    self.playing = playing
    return true
  }

  mutating func nextPoll(_ running: [MusicPlayer]) -> MusicPlayer? {
    if let preferred { return running.contains(preferred) ? preferred : nil }
    if let active, playing, running.contains(active) { return active }
    guard !running.isEmpty else { return nil }
    let next = running[cursor % running.count]
    cursor = (cursor + 1) % running.count
    return next
  }
}
