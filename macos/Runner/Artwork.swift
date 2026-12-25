import Cocoa
import ImageIO

// Stream and poll payloads can omit metadata or use different item identifiers.
struct CoverKey {
  let player: MusicPlayer
  let title: String
  var artist: String
  var album: String

  init(_ player: MusicPlayer, _ track: [String: Any]) {
    func field(_ name: String) -> String {
      (track[name] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }
    self.player = player
    title = field("title")
    artist = field("artist")
    album = field("album")
  }

  func matches(_ other: CoverKey) -> Bool {
    guard player == other.player else { return false }
    guard title == other.title else { return false }
    guard compatible(artist, other.artist) else { return false }
    return compatible(album, other.album)
  }

  private func compatible(_ current: String, _ incoming: String) -> Bool {
    if current.isEmpty || incoming.isEmpty { return true }
    return current == incoming
  }

  // Preserve known fields so a sparse sample cannot hide a later album change.
  mutating func merge(_ next: CoverKey) -> Bool {
    guard matches(next) else { return false }
    if artist.isEmpty { artist = next.artist }
    if album.isEmpty { album = next.album }
    return true
  }
}

// Use ImageIO downsampling off the main thread. Never send full artwork to Flutter.
func thumbnail(_ encoded: String?) -> Data? {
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
