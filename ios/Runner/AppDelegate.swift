import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var shift_alarm_bridge: ShiftAlarmBridge?
  private var invitation_links: InvitationLinks?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engine_bridge: FlutterImplicitEngineBridge) {
    if let registrar = engine_bridge.pluginRegistry.registrar(forPlugin: "ShiftMateInvitationLinks") {
      let links = InvitationLinks(messenger: registrar.messenger())
      invitation_links = links
      registrar.addSceneDelegate(links)
    }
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

private final class InvitationLinks: NSObject, FlutterSceneLifeCycleDelegate {
  private let channel: FlutterMethodChannel
  private var pending_link: String?

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "shiftmate/invitation_links", binaryMessenger: messenger)
    super.init()
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "takeLink" else {
        result(FlutterMethodNotImplemented)
        return
      }
      let pending = self?.pending_link
      self?.pending_link = nil
      result(pending)
    }
  }

  func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connection_options: UIScene.ConnectionOptions?
  ) -> Bool {
    guard let connection_options else { return false }
    let urls = connection_options.urlContexts.map(\.url)
      + connection_options.userActivities.compactMap(\.webpageURL)
    // Preserve delivery of the rest of the launch options to other plugins.
    _ = urls.first(where: receiveInvitation)
    return false
  }

  func scene(_ scene: UIScene, openURLContexts url_contexts: Set<UIOpenURLContext>) -> Bool {
    // A mixed batch still needs to reach login and other plugin handlers.
    let handled = url_contexts.map { receiveInvitation($0.url) }
    return !handled.isEmpty && handled.allSatisfy { $0 }
  }

  func scene(_ scene: UIScene, continue user_activity: NSUserActivity) -> Bool {
    guard let url = user_activity.webpageURL else { return false }
    return receiveInvitation(url)
  }

  private func receiveInvitation(_ url: URL) -> Bool {
    guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
      return false
    }
    let https_invitation = components.scheme == "https"
      && components.host == "www.shiftmate.co.kr"
      && components.percentEncodedPath.hasPrefix("/invite/")
    let kakao_invitation = components.scheme?.hasPrefix("kakao") == true
      && components.host == "kakaolink"
    guard https_invitation || kakao_invitation else { return false }
    pending_link = url.absoluteString
    channel.invokeMethod("linkAvailable", arguments: nil)
    return true
  }
}
