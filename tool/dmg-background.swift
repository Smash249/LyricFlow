import AppKit

let width = 1320
let height = 800
let image = NSImage(size: NSSize(width: width, height: height))
image.lockFocus()

let bounds = NSRect(x: 0, y: 0, width: width, height: height)
NSColor(calibratedRed: 0.07, green: 0.09, blue: 0.14, alpha: 1).setFill()
bounds.fill()

let glow = NSGradient(colors: [
  NSColor(calibratedRed: 0.44, green: 0.96, blue: 0.85, alpha: 0.16),
  NSColor(calibratedRed: 0.07, green: 0.09, blue: 0.14, alpha: 0),
])
glow?.draw(in: NSRect(x: -80, y: 280, width: 720, height: 620), relativeCenterPosition: .zero)

let glow2 = NSGradient(colors: [
  NSColor(calibratedRed: 0.80, green: 0.58, blue: 1.0, alpha: 0.14),
  NSColor(calibratedRed: 0.07, green: 0.09, blue: 0.14, alpha: 0),
])
glow2?.draw(in: NSRect(x: 720, y: -80, width: 700, height: 560), relativeCenterPosition: .zero)

func drawCentered(_ text: String, y: CGFloat, size: CGFloat, weight: NSFont.Weight, color: NSColor) {
  let font = NSFont.systemFont(ofSize: size, weight: weight)
  let attrs: [NSAttributedString.Key: Any] = [
    .font: font,
    .foregroundColor: color,
  ]
  let drawn = NSAttributedString(string: text, attributes: attrs)
  let textSize = drawn.size()
  drawn.draw(at: NSPoint(x: (CGFloat(width) - textSize.width) / 2, y: y))
}

drawCentered("LyricFlow", y: 680, size: 42, weight: .bold, color: .white)
drawCentered("把左侧图标拖到右侧「应用程序」即可安装", y: 628, size: 24, weight: .medium,
             color: NSColor(calibratedWhite: 0.78, alpha: 1))

let arrow = NSBezierPath()
arrow.lineWidth = 10
arrow.lineCapStyle = .round
arrow.lineJoinStyle = .round
arrow.move(to: NSPoint(x: 560, y: 310))
arrow.line(to: NSPoint(x: 760, y: 310))
arrow.move(to: NSPoint(x: 724, y: 346))
arrow.line(to: NSPoint(x: 768, y: 310))
arrow.line(to: NSPoint(x: 724, y: 274))
NSColor(calibratedRed: 0.54, green: 0.96, blue: 0.85, alpha: 0.95).setStroke()
arrow.stroke()

image.unlockFocus()

guard let tiff = image.tiffRepresentation,
      let rep = NSBitmapImageRep(data: tiff),
      let png = {
        rep.size = NSSize(width: 660, height: 400)
        return rep.representation(using: .png, properties: [:])
      }()
else {
  fputs("failed to render DMG background\n", stderr)
  exit(1)
}

let out = CommandLine.arguments.count > 1
  ? CommandLine.arguments[1]
  : "background.png"
try png.write(to: URL(fileURLWithPath: out))
