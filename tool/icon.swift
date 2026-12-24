import AppKit

let folder = "macos/Runner/Assets.xcassets/AppIcon.appiconset"
let colors = [0x70FFE3, 0x82C6FF, 0xCF94FF].map { value in
  NSColor(srgbRed: CGFloat(value >> 16) / 255, green: CGFloat((value >> 8) & 255) / 255,
          blue: CGFloat(value & 255) / 255, alpha: 1)
}
for size in [16, 32, 64, 128, 256, 512, 1024] {
  let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
  let scale = CGFloat(size) / 1024
  NSGraphicsContext.current!.cgContext.scaleBy(x: scale, y: scale)
  let plate = NSBezierPath(roundedRect: NSRect(x: 92, y: 92, width: 840, height: 840),
                           xRadius: 194, yRadius: 194)
  NSGradient(starting: NSColor(srgbRed: 0.06, green: 0.09, blue: 0.16, alpha: 1),
             ending: NSColor(srgbRed: 0.2, green: 0.19, blue: 0.36, alpha: 1))!
    .draw(in: plate, angle: 65)
  let bars = NSBezierPath()
  for (i, height) in [120, 320, 510, 252, 420, 182].enumerated() {
    let y = 512 - height / 2 + [0, 40, -15, 10, 30, -10][i]
    bars.appendRoundedRect(NSRect(x: 211 + i * 106, y: y, width: 72, height: height),
                           xRadius: 36, yRadius: 36)
  }
  NSGradient(colors: colors)!.draw(in: bars, angle: 0)
  NSGraphicsContext.restoreGraphicsState()
  try bitmap.representation(using: .png, properties: [:])!
    .write(to: URL(fileURLWithPath: "\(folder)/app_icon_\(size).png"))
}
