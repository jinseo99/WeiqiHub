import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  var nativeBridge: NativeBridge?
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    let controller = window?.rootViewController as! FlutterViewController
    nativeBridge = NativeBridge()
    nativeBridge?.register(with: controller.binaryMessenger)
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}