import AlarmKit
import Flutter
import UIKit

private let work_prefix = "534d4101-"
private let test_id = "534d5401-df03-4fd4-94bd-acde6fde8140"

final class ShiftAlarmBridge: NSObject, FlutterStreamHandler {
  private let methods: FlutterMethodChannel
  private let events: FlutterEventChannel
  private var alarm_observation: Task<Void, Never>?
  private var authorization_observation: Task<Void, Never>?
  private var timezone_observation: Task<Void, Never>?
  private var action_observation: Task<Void, Never>?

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
    action_observation?.cancel()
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
    action_observation = Task { @MainActor in
      for await _ in NotificationCenter.default.notifications(named: ShiftAlarmActions.changed) {
        guard !Task.isCancelled else { break }
        eventSink("alarm_action")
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
    action_observation?.cancel()
    alarm_observation = nil
    authorization_observation = nil
    timezone_observation = nil
    action_observation = nil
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
      let actions = ShiftAlarmActions.shared
      let arguments = call.arguments as? [String: Any]
      switch call.method {
      case "authorization":
        result(Self.authorizationValue(manager.authorizationState))
      case "requestAuthorization":
        result(Self.authorizationValue(try await manager.requestAuthorization()))
      case "list":
        let alarms = try manager.alarms.compactMap { alarm -> [String: Any]? in
          let id = alarm.id.uuidString.lowercased()
          guard isManaged(id), let slot = ShiftAlarmActions.slot(alarm) else { return nil }
          return [
            "id": id,
            "at": slot.at,
            "scheduled": alarm.state == .scheduled,
          ]
        }
        result(alarms)
      case "schedule":
        guard let raw_id = arguments?["id"] as? String, raw_id.hasPrefix(work_prefix),
              let epoch = arguments?["at"] as? NSNumber,
              let title = arguments?["title"] as? String, !title.isEmpty,
              let group_payload = arguments?["group"] as? [String: Any],
              let index = arguments?["index"] as? Int,
              let color = arguments?["color"] as? NSNumber,
              let secondary = (arguments?["secondary"] as? String).flatMap(ShiftAlarmSecondary.init)
        else { throw ShiftAlarmActionError.invalid_arguments }
        let group = try JSONDecoder().decode(
          ShiftAlarmGroup.self, from: JSONSerialization.data(withJSONObject: group_payload)
        )
        guard group.isValid, !group.is_test, group.slots.indices.contains(index),
              group.slots[index] == ShiftAlarmSlot(id: raw_id, at: epoch.int64Value),
              group.slots.allSatisfy({ $0.id.hasPrefix(work_prefix) }),
              color.int64Value >= 0, color.int64Value <= Int64(UInt32.max) else {
          throw ShiftAlarmActionError.invalid_arguments
        }
        try await actions.schedule(
          .init(group: group, index: index, generation: UUID().uuidString,
                title: title, color: color.uint32Value, secondary: secondary),
          legacy_title: arguments?["legacy_title"] as? String
        )
        result(nil)
      case "cancel":
        guard let raw_id = arguments?["id"] as? String, isManaged(raw_id),
              let id = UUID(uuidString: raw_id) else {
          result(FlutterError(code: "invalid_arguments", message: nil, details: nil))
          return
        }
        // Fetch again so retrying a cancellation is safe after daemon removal.
        if let alarm = try manager.alarms.first(where: { $0.id == id }) {
          if raw_id.hasPrefix(work_prefix) {
            guard alarm.state == .scheduled, let slot = ShiftAlarmActions.slot(alarm),
                  slot.at > ShiftAlarmActions.epoch(Date()) else {
              throw ShiftAlarmActionError.elapsed
            }
          }
          try manager.cancel(id: id)
        }
        result(nil)
      case "setScope":
        try actions.setScope(arguments?["scope"] as? String, forget: arguments?["forget"] as? String)
        result(nil)
      case "deviceState":
        guard let scope = arguments?["scope"] as? String else {
          throw ShiftAlarmActionError.invalid_arguments
        }
        result(try actions.deviceState(scope: scope, retry: arguments?["retry"] as? Bool ?? false))
      case "prune":
        guard let scope = arguments?["scope"] as? String,
              let start = arguments?["start"] as? String, let end = arguments?["end"] as? String,
              let work_ids = arguments?["work_ids"] as? [String] else {
          throw ShiftAlarmActionError.invalid_arguments
        }
        try actions.prune(scope: scope, start: start, end: end, work_ids: Set(work_ids))
        result(nil)
      case "alarmAction":
        guard let scope = arguments?["scope"] as? String,
              let work_id = arguments?["work_id"] as? String,
              let revision = arguments?["revision"] as? String,
              let action = arguments?["action"] as? String else {
          throw ShiftAlarmActionError.invalid_arguments
        }
        try actions.action(.init(scope: scope, work_id: work_id, revision: revision), action: action)
        result(nil)
      case "testAlarm":
        guard let scope = arguments?["scope"] as? String,
              let name = arguments?["name"] as? String, !name.isEmpty,
              let color = arguments?["color"] as? NSNumber,
              let secondary = (arguments?["secondary"] as? String).flatMap(ShiftAlarmSecondary.init)
        else { throw ShiftAlarmActionError.invalid_arguments }
        try await actions.testAlarm(scope: scope, name: name, color: color.uint32Value, secondary: secondary)
        result(nil)
      case "openSettings":
        guard let url = URL(string: UIApplication.openSettingsURLString) else {
          result(false)
          return
        }
        result(await UIApplication.shared.open(url))
      case "readJournal":
        let url = try ShiftAlarmStore.file("reservations.json")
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
        let url = try ShiftAlarmStore.file("reservations.json")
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
    } catch let error as ShiftAlarmActionError {
      result(FlutterError(code: error.rawValue, message: nil, details: nil))
    } catch {
      result(FlutterError(code: "alarm_operation_failed", message: nil, details: nil))
    }
  }

  private func isManaged(_ id: String) -> Bool {
    id.hasPrefix(work_prefix) || id == test_id || id.hasPrefix(shift_alarm_test_prefix)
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

}
