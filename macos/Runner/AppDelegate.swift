import ServiceManagement
import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return false
  }

  override func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
    (sender.windows.first { $0 is MainFlutterWindow } as? MainFlutterWindow)?.showPanel()
    return true
  }
  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }
}

/// macOS owns this preference, including changes in System Settings.
enum MusicLoginItem {
  private static let service = SMAppService.loginItem(
    identifier: (Bundle.main.bundleIdentifier ?? "") + ".MusicLauncher"
  )

  static var state: String {
    switch service.status {
    case .enabled: return "enabled"
    case .requiresApproval: return "approval"
    case .notRegistered: return "disabled"
    default: return "unavailable"
    }
  }

  static func setEnabled(_ enabled: Bool) throws -> String {
    if enabled {
      if service.status == .notRegistered { try service.register() }
      if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
    } else if service.status != .notRegistered {
      try service.unregister()
    }
    return state
  }
}
