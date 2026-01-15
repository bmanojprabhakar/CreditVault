import Flutter
import UIKit
import LocalAuthentication

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Configure window for proper UI hierarchy
    if let window = self.window {
      window.backgroundColor = UIColor.systemBackground
    }

    // Register plugins
    GeneratedPluginRegistrant.register(with: self)

    // Configure app for security
    configureSecuritySettings()

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  override func applicationDidEnterBackground(_ application: UIApplication) {
    // Hide sensitive content when app goes to background
    if let window = self.window {
      let overlayView = UIView(frame: window.bounds)
      overlayView.backgroundColor = UIColor.systemBackground
      overlayView.tag = 999
      window.addSubview(overlayView)
    }
    super.applicationDidEnterBackground(application)
  }

  override func applicationWillEnterForeground(_ application: UIApplication) {
    // Remove overlay when app becomes active
    if let window = self.window {
      window.viewWithTag(999)?.removeFromSuperview()
    }
    super.applicationWillEnterForeground(application)
  }

  private func configureSecuritySettings() {
    // Prevent screenshots in app switcher
    NotificationCenter.default.addObserver(
      forName: UIApplication.willResignActiveNotification,
      object: nil,
      queue: .main
    ) { _ in
      if let window = self.window {
        let overlayView = UIView(frame: window.bounds)
        overlayView.backgroundColor = UIColor.systemBackground
        overlayView.tag = 998
        window.addSubview(overlayView)
      }
    }

    NotificationCenter.default.addObserver(
      forName: UIApplication.didBecomeActiveNotification,
      object: nil,
      queue: .main
    ) { _ in
      if let window = self.window {
        window.viewWithTag(998)?.removeFromSuperview()
      }
    }
  }
}
