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
    if let registrar = engine_bridge.pluginRegistry.registrar(forPlugin: "ShiftMateDisplayMetrics") {
      registerDisplayMetrics(with: registrar)
    }
    shift_alarm_bridge = ShiftAlarmBridge(
      messenger: engine_bridge.applicationRegistrar.messenger()
    )
  }

  private func registerDisplayMetrics(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "shiftmate/display_metrics",
      binaryMessenger: registrar.messenger()
    )
    channel.setMethodCallHandler { [weak registrar] call, result in
      guard call.method == "getDisplayMetrics" else {
        result(FlutterMethodNotImplemented)
        return
      }
      let screen = registrar?.viewController?.viewIfLoaded?.window?.windowScene?.screen
        ?? UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
          .first { $0.session.role == .windowApplication }?.screen
      guard let screen else {
        result(nil)
        return
      }

      let native_size = screen.nativeBounds.size
      let portrait_reference: CGSize
      // The Plus and mini panels downsample a larger UIKit canvas.
      switch (native_size.width, native_size.height, screen.scale) {
      case (1080, 1920, 3): portrait_reference = CGSize(width: 414, height: 736)
      case (1080, 2340, 3): portrait_reference = CGSize(width: 375, height: 812)
      default:
        portrait_reference = CGSize(
          width: native_size.width / screen.scale,
          height: native_size.height / screen.scale
        )
      }
      let current_size = screen.bounds.size
      let reference_size = current_size.width > current_size.height
        ? CGSize(width: portrait_reference.height, height: portrait_reference.width)
        : portrait_reference
      result([
        "horizontal_scale": Double(current_size.width / reference_size.width),
        "vertical_scale": Double(current_size.height / reference_size.height),
      ])
    }
  }
}
