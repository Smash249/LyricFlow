import Cocoa

/// These styles only change on audio samples. Drawing them on demand avoids
/// a separate Flutter engine and a full-display Metal surface.
final class NativeDockSpectrum: NSView {
  enum Mode: Int {
    case bars = 4, mountains = 5, matrix = 7
  }

  private var mode = Mode.mountains
  private var colors: [Int] = []
  private var gradient: CGGradient?
  private var bands: [Double] = []
  private var silence: Timer?
  private var deadline: TimeInterval = 0
  private let monitor: FrameMonitor
  static let height: CGFloat = 40

  init(monitor: FrameMonitor) {
    self.monitor = monitor
    super.init(frame: .zero)
  }

  required init?(coder: NSCoder) { nil }

  func configure(_ mode: Mode, colors: [Int]) {
    guard colors.count == 3 else { return }
    if self.mode == mode && self.colors == colors { return }
    self.mode = mode
    self.colors = colors
    let edge: CGFloat = mode == .bars ? 90.0 / 255 : 0
    let stops = [colors[0]] + colors + [colors[2]]
    let components: [CGFloat] = stops.enumerated().flatMap { index, rgb in
      let alpha: CGFloat = index == 0 || index == 4 ? edge : 1
      return [CGFloat((rgb >> 16) & 255) / 255, CGFloat((rgb >> 8) & 255) / 255,
              CGFloat(rgb & 255) / 255, alpha]
    }
    gradient = CGGradient(colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
                          colorComponents: components, locations: [0, 0.22, 0.5, 0.78, 1], count: 5)
    needsDisplay = true
  }

  func displayBands(_ values: [Double]) {
    guard !values.isEmpty else { clear(); return }
    bands = values
    needsDisplay = true
    deadline = ProcessInfo.processInfo.systemUptime + 0.5
    if silence == nil { scheduleSilenceCheck(after: 0.5) }
  }

  private func scheduleSilenceCheck(after delay: TimeInterval) {
    silence = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { [weak self] _ in
      guard let self else { return }
      let remaining = self.deadline - ProcessInfo.processInfo.systemUptime
      if remaining > 0 { self.scheduleSilenceCheck(after: remaining) }
      else { self.clear() }
    }
  }

  func clear() {
    silence?.invalidate()
    silence = nil
    bands = []
    needsDisplay = true
  }

  override func draw(_ dirtyRect: NSRect) {
    guard let context = NSGraphicsContext.current?.cgContext else { return }
    context.clear(dirtyRect)
    guard !bands.isEmpty, let gradient, bounds.width > 0 else { return }
    let start = ProcessInfo.processInfo.systemUptime
    let renderer = DockSpectrumRenderer(width: bounds.width, bands: bands)
    renderer.draw(mode) { path, alpha in
      context.saveGState()
      context.addPath(path)
      context.clip()
      context.setAlpha(alpha)
      context.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: bounds.width, y: 0), options: [])
      context.restoreGState()
    }
    monitor.recordDraw(seconds: ProcessInfo.processInfo.systemUptime - start)
  }
}

/// Bottom-origin equivalents of FrequencyPainter's audio-driven paths.
struct DockSpectrumRenderer {
  let width: CGFloat
  let bands: [Double]
  typealias Fill = (CGPath, CGFloat) -> Void

  func draw(_ mode: NativeDockSpectrum.Mode, fill: Fill) {
    guard width > 0, !bands.isEmpty else { return }
    switch mode {
    case .mountains: mountains(fill)
    case .bars: bars(fill)
    case .matrix: matrix(fill)
    }
  }

  private func sample(_ distance: Double) -> Double {
    let position = min(1, abs(distance)) * Double(bands.count - 1)
    let start = Int(position)
    let end = min(bands.count - 1, start + 1)
    let value = bands[start] + (bands[end] - bands[start]) * (position - Double(start))
    return min(1, max(0, value))
  }

  private func mountains(_ fill: Fill) {
    for layer in 0..<3 {
      let path = CGMutablePath()
      path.move(to: .zero)
      for i in 0...160 {
        let t = Double(i) / 160
        let level = sample(2 * (t + 0.024 * Double(layer)) - 1)
        let height = min(47 * level, 32 + (47 * level - 32) / 3)
        path.addLine(to: CGPoint(x: t * width, y: height * (1 - Double(layer) * 0.24)))
      }
      path.addLine(to: CGPoint(x: width, y: 0))
      path.closeSubpath()
      fill(path, CGFloat(85 + layer * 32) / 255)
    }
  }

  private func bars(_ fill: Fill) {
    let count = min(100, max(12, Int((width / 10).rounded())))
    let step = width / CGFloat(count)
    let peak = bands.max() ?? 0
    let bass = bands.prefix(12).reduce(0, +) / Double(min(12, bands.count))
    let mean = bands.reduce(0, +) / Double(bands.count)
    let crest = peak * (1 - 0.18 * mean)
    let center = (count - 1) / 2
    let radius = step * 0.28
    let path = CGMutablePath()
    for i in 0...center {
      let distance = Double(center - i) / Double(center)
      let response = peak > 0 ? (0.62 * sample(distance) + 0.28 * bass) / peak : 0
      let amplitude = crest * (1 - (1 - exp(-distance * 8)) * (0.9 - response))
      let height = 3 + 28 * amplitude * (1 - 0.52 * distance)
      let x = (CGFloat(i) + 0.5) * step
      func append(at middle: CGFloat) {
        let rect = CGRect(x: middle - radius, y: 0, width: radius * 2, height: height)
        let corner = min(radius, height / 2)
        path.addRoundedRect(in: rect, cornerWidth: corner, cornerHeight: corner)
      }
      append(at: x)
      if i != count - 1 - i { append(at: width - x) }
    }
    fill(path, 1)
  }

  private func matrix(_ fill: Fill) {
    let count = min(100, max(12, Int((width / 13).rounded())))
    let step = width / CGFloat(count)
    let body = CGMutablePath(), caps = CGMutablePath()
    for i in 0..<count {
      let t = (Double(i) + 0.5) / Double(count)
      let top = Int((sample(2 * t - 1) * 7).rounded())
      for j in 0...top {
        let rect = CGRect(x: t * width - step * 0.36, y: Double(j) * 36 / 7,
                          width: step * 0.72, height: 3.5)
        let path = j == top ? caps : body
        path.addRoundedRect(in: rect, cornerWidth: 1, cornerHeight: 1)
      }
    }
    if !body.isEmpty { fill(body, 0.55) }
    fill(caps, 1)
  }
}
