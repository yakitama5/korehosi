import UIKit
import Flutter

@UIApplicationMain
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    // Share Extension を追加した構成だけで有効にする (documents/ios-share-extension.md)
    #if INCOMING_SHARE
      if let registrar = registrar(forPlugin: "IncomingShareChannel") {
        IncomingShareChannel.register(messenger: registrar.messenger())
      }
    #endif
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
