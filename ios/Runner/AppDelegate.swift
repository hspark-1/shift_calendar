import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var shift_alarm_bridge: ShiftAlarmBridge?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engine_bridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engine_bridge.pluginRegistry)
    shift_alarm_bridge = ShiftAlarmBridge(
      messenger: engine_bridge.applicationRegistrar.messenger()
    )
  }
}
