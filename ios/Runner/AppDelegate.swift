import UIKit
import Flutter

@UIApplicationMain
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    RandomDreamPlugin.register(with: registrar(forPlugin: "RandomDreamPlugin")!)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
