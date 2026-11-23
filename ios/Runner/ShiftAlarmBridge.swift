import AlarmKit
import Flutter
import SwiftUI
import UIKit

private let work_prefix = "534d4101-"
private let test_id = "534d5401-df03-4fd4-94bd-acde6fde8140"

final class ShiftAlarmBridge: NSObject, FlutterStreamHandler {
  private let methods: FlutterMethodChannel
  private let events: FlutterEventChannel
  private var alarm_observation: Task<Void, Never>?
  private var authorization_observation: Task<Void, Never>?
  private var timezone_observation: Task<Void, Never>?

  init(messenger: FlutterBinaryMessenger) {
    methods = FlutterMethodChannel(name: "shiftmate/shift_alarm", binaryMessenger: messenger)
    events = FlutterEventChannel(name: "shiftmate/shift_alarm_events", binaryMessenger: messenger)
    super.init()
    methods.setMethodCallHandler { [weak self] call, result in
      guard let self else {
        result(FlutterMethodNotImplemented)
        return
      }
      Task { @MainActor in
        await self.handle(call, result: result)
      }
    }
    events.setStreamHandler(self)
  }

  deinit {
    alarm_observation?.cancel()
    authorization_observation?.cancel()
    timezone_observation?.cancel()
  }

  func onListen(withArguments arguments: Any?, eventSink: @escaping FlutterEventSink) -> FlutterError? {
    guard #available(iOS 26.0, *) else { return nil }
    stopObserving()
    alarm_observation = Task { @MainActor in
      for await _ in AlarmManager.shared.alarmUpdates {
        guard !Task.isCancelled else { break }
        eventSink("alarms")
      }
    }
    authorization_observation = Task { @MainActor in
      for await value in AlarmManager.shared.authorizationUpdates {
        guard !Task.isCancelled else { break }
        eventSink("authorization:\(Self.authorizationValue(value))")
      }
    }
    timezone_observation = Task { @MainActor in
      for await _ in NotificationCenter.default.notifications(named: .NSSystemTimeZoneDidChange) {
        guard !Task.isCancelled else { break }
        eventSink("timezone")
      }
    }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    stopObserving()
    return nil
  }

  private func stopObserving() {
    alarm_observation?.cancel()
    authorization_observation?.cancel()
    timezone_observation?.cancel()
    alarm_observation = nil
    authorization_observation = nil
    timezone_observation = nil
  }

  @MainActor
  private func handle(_ call: FlutterMethodCall, result: FlutterResult) async {
    if call.method == "isSupported" {
      if #available(iOS 26.0, *) {
        result(true)
      } else {
        result(false)
      }
      return
    }
    guard #available(iOS 26.0, *) else {
      result(FlutterError(code: "unsupported", message: nil, details: nil))
      return
    }

    do {
      let manager = AlarmManager.shared
      let arguments = call.arguments as? [String: Any]
      switch call.method {
      case "authorization":
        result(Self.authorizationValue(manager.authorizationState))
      case "requestAuthorization":
        result(Self.authorizationValue(try await manager.requestAuthorization()))
      case "list":
        let alarms = try manager.alarms.compactMap { alarm -> [String: Any]? in
          let id = alarm.id.uuidString.lowercased()
          guard isManaged(id), let schedule = alarm.schedule,
                case let .fixed(at) = schedule else { return nil }
          return [
            "id": id,
            "at": Int64((at.timeIntervalSince1970 * 1000).rounded()),
            "scheduled": alarm.state == .scheduled,
          ]
        }
        result(alarms)
      case "schedule":
        guard let raw_id = arguments?["id"] as? String, isManaged(raw_id),
              let id = UUID(uuidString: raw_id),
              let epoch = arguments?["at"] as? NSNumber,
              let title = arguments?["title"] as? String, !title.isEmpty else {
          result(FlutterError(code: "invalid_arguments", message: nil, details: nil))
          return
        }
        let at = Date(timeIntervalSince1970: epoch.doubleValue / 1000)
        guard at > Date() else {
          result(FlutterError(code: "elapsed", message: nil, details: nil))
          return
        }
        guard manager.authorizationState == .authorized else {
          result(FlutterError(code: "permission", message: nil, details: nil))
          return
        }
        let attributes = AlarmAttributes<ShiftAlarmMetadata>(
          presentation: AlarmPresentation(alert: makeAlert(title)),
          tintColor: Color(uiColor: .systemBlue)
        )
        _ = try await manager.schedule(id: id, configuration: .alarm(
          schedule: .fixed(at), attributes: attributes
        ))
        result(nil)
      case "cancel":
        guard let raw_id = arguments?["id"] as? String, isManaged(raw_id),
              let id = UUID(uuidString: raw_id) else {
          result(FlutterError(code: "invalid_arguments", message: nil, details: nil))
          return
        }
        // Fetch again so retrying a cancellation is safe after daemon removal.
        if try manager.alarms.contains(where: { $0.id == id }) {
          try manager.cancel(id: id)
        }
        result(nil)
      case "openSettings":
        guard let url = URL(string: UIApplication.openSettingsURLString) else {
          result(false)
          return
        }
        result(await UIApplication.shared.open(url))
      case "readJournal":
        let url = try journalURL()
        do {
          result(try String(contentsOf: url, encoding: .utf8))
        } catch let error as NSError where error.domain == NSCocoaErrorDomain
          && error.code == NSFileReadNoSuchFileError {
          result(nil)
        }
      case "writeJournal":
        guard let payload = call.arguments as? String else {
          result(FlutterError(code: "invalid_arguments", message: nil, details: nil))
          return
        }
        let url = try journalURL()
        try Data(payload.utf8).write(
          to: url,
          options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication]
        )
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    } catch AlarmManager.AlarmError.maximumLimitReached {
      result(FlutterError(code: "maximum_limit_reached", message: nil, details: nil))
    } catch {
      result(FlutterError(code: "alarm_operation_failed", message: nil, details: nil))
    }
  }

  private func journalURL() throws -> URL {
    let base = try FileManager.default.url(
      for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
    )
    var directory = base.appendingPathComponent("ShiftAlarm", isDirectory: true)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    var values = URLResourceValues()
    values.isExcludedFromBackup = true
    try directory.setResourceValues(values)
    return directory.appendingPathComponent("reservations.json", isDirectory: false)
  }

  private func isManaged(_ id: String) -> Bool {
    id.hasPrefix(work_prefix) || id == test_id
  }

  @available(iOS 26.0, *)
  private static func authorizationValue(_ value: AlarmManager.AuthorizationState) -> String {
    switch value {
    case .notDetermined: return "not_determined"
    case .denied: return "denied"
    case .authorized: return "authorized"
    @unknown default: return "unknown"
    }
  }

  @available(iOS 26.0, *)
  private func makeAlert(_ title: String) -> AlarmPresentation.Alert {
    let resource = LocalizedStringResource(stringLiteral: title)
    if #available(iOS 26.1, *) {
      return AlarmPresentation.Alert(title: resource)
    } else {
      return makeInitialAlert(resource)
    }
  }

  @available(iOS, introduced: 26.0, obsoleted: 26.1)
  private func makeInitialAlert(_ title: LocalizedStringResource) -> AlarmPresentation.Alert {
    AlarmPresentation.Alert(
      title: title,
      stopButton: AlarmButton(text: "중지", textColor: .white, systemImageName: "stop.fill")
    )
  }
}

@available(iOS 26.0, *)
private struct ShiftAlarmMetadata: AlarmMetadata {}
