import Cocoa

// Clicking the overlay must not activate the hidden settings engine or take
// keyboard focus from the app under the lyrics.
final class LyricsWindow: NSPanel {
  override var canBecomeKey: Bool { false }
  override var canBecomeMain: Bool { false }
  private var dragStart: NSEvent?
  var locked = false
  var onPress: ((NSEvent) -> Void)?
  private var consumingPress = false

  func installContent(_ controller: NSViewController) {
    // AppKit sizes the panel to the incoming view, which starts at zero
    // when Flutter is created on demand after playback begins.
    let target = frame
    contentViewController = controller
    setFrame(target, display: true)
  }

  override func sendEvent(_ event: NSEvent) {
    // Keep ownership through mouse-up even if the hold unlocks the panel mid-press.
    switch event.type {
    case .leftMouseDown:
      consumingPress = locked
      dragStart = locked ? nil : event
    case .leftMouseDragged: break
    case .leftMouseUp: dragStart = nil
    default: super.sendEvent(event); return
    }
    if consumingPress {
      if locked { onPress?(event) }
      if event.type == .leftMouseUp { consumingPress = false }
      return
    }
    super.sendEvent(event)
  }

  func dragLyrics() {
    guard !ignoresMouseEvents, let event = dragStart, NSEvent.pressedMouseButtons & 1 != 0 else { return }
    dragStart = nil
    performDrag(with: event)
  }
}

struct LyricsHold {
  enum Action { case none, start, cancel, unlock }
  static let durationMs = 800
  private var pressed: Bool
  private var start: (point: NSPoint, time: TimeInterval)?
  var active: Bool { start != nil }

  init(pressed: Bool = false) { self.pressed = pressed }

  mutating func sample(_ point: NSPoint, inside: Bool, pressed down: Bool, now: TimeInterval) -> Action {
    defer { pressed = down }
    guard let origin = start else {
      // Entering with the button already down is a drag, not a new hold.
      guard inside else { return .none }
      guard down && !pressed else { return .none }
      start = (point, now)
      return .start
    }
    guard down, inside, hypot(point.x - origin.point.x, point.y - origin.point.y) <= 8 else {
      start = nil
      return .cancel
    }
    guard now >= origin.time + Double(Self.durationMs) / 1000 else { return .none }
    start = nil
    return .unlock
  }
}
