import Cocoa

// Runs only when the user enables the LyricFlow login item. No polling,
// playback metadata, audio capture or Flutter engine is needed here.
final class MusicLauncher {
  private let host: Bundle
  private var opening = false
  private var observer: NSObjectProtocol?

  init(host: Bundle) { self.host = host }

  func start() {
    observer = NSWorkspace.shared.notificationCenter.addObserver(
      forName: NSWorkspace.didLaunchApplicationNotification, object: nil, queue: .main
    ) { [weak self] notification in
      let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
      guard let id = app?.bundleIdentifier, MusicPlayer(rawValue: id) != nil else { return }
      self?.openIfNeeded()
    }
    // Login restoration may have started a player before this helper.
    if MusicPlayer.allCases.contains(where: { $0.running }) { openIfNeeded() }
  }

  private func openIfNeeded() {
    guard !opening, let id = host.bundleIdentifier else { return }
    guard NSRunningApplication.runningApplications(withBundleIdentifier: id).isEmpty else { return }
    opening = true
    let configuration = NSWorkspace.OpenConfiguration()
    configuration.activates = false
    configuration.createsNewApplicationInstance = false
    NSWorkspace.shared.openApplication(at: host.bundleURL, configuration: configuration) { [weak self] _, error in
      DispatchQueue.main.async {
        self?.opening = false
        if let error { NSLog("LyricFlow launch failed: %@", error.localizedDescription) }
      }
    }
  }
}

// Contents/Library/LoginItems/LyricFlowLauncher.app
let hostURL = (0..<4).reduce(Bundle.main.bundleURL) { url, _ in url.deletingLastPathComponent() }
guard let host = Bundle(url: hostURL), let id = host.bundleIdentifier,
      Bundle.main.bundleIdentifier == id + ".MusicLauncher" else { exit(0) }
let launcher = MusicLauncher(host: host)
launcher.start()
RunLoop.main.run()
