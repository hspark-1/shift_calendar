import ActivityKit
import AlarmKit
import AppIntents
import SwiftUI
import UIKit

let shift_alarm_test_prefix = "534d5402-"

@available(iOS 26.0, *)
struct StopShiftAlarmIntent: LiveActivityIntent {
  static let title: LocalizedStringResource = "출근 알람 중지"
  static let supportedModes: IntentModes = .background
  static let isDiscoverable = false

  @Parameter(title: "알람 ID") var alarm_id: String
  @Parameter(title: "예약 세대") var generation: String

  init() {}
  init(_ reference: ShiftAlarmReference) {
    alarm_id = reference.id
    generation = reference.generation
  }

  @MainActor
  func perform() async throws -> some IntentResult {
    try ShiftAlarmActions.shared.recordStop(.init(id: alarm_id, generation: generation))
    return .result()
  }
}

@available(iOS 26.0, *)
struct CancelRemainingShiftAlarmsIntent: LiveActivityIntent {
  static let title: LocalizedStringResource = "남은 알람 모두 끄기"
  static let supportedModes: IntentModes = .background
  static let isDiscoverable = false

  @Parameter(title: "알람 ID") var alarm_id: String
  @Parameter(title: "예약 세대") var generation: String

  init() {}
  init(_ reference: ShiftAlarmReference) {
    alarm_id = reference.id
    generation = reference.generation
  }

  @MainActor
  func perform() async throws -> some IntentResult {
    try ShiftAlarmActions.shared.cancelRemaining(.init(id: alarm_id, generation: generation))
    return .result()
  }
}

@available(iOS 26.0, *)
// Retain the type for alarms already scheduled with this intent identifier.
struct OpenShiftAlarmIntent: LiveActivityIntent {
  static let title: LocalizedStringResource = "남은 알람 모두 끄기"
  static let supportedModes: IntentModes = .background
  static let isDiscoverable = false

  @Parameter(title: "알람 ID") var alarm_id: String
  @Parameter(title: "예약 세대") var generation: String

  init() {}

  @MainActor
  func perform() async throws -> some IntentResult {
    try ShiftAlarmActions.shared.cancelRemaining(.init(id: alarm_id, generation: generation))
    return .result()
  }
}

enum ShiftAlarmActionError: String, Error {
  case invalid_arguments, elapsed, permission, suppressed, scope_changed, replacement_failed
}

@available(iOS 26.0, *)
private struct ShiftAlarmMetadata: AlarmMetadata {}

@available(iOS 26.0, *)
@MainActor
final class ShiftAlarmActions {
  static let shared = ShiftAlarmActions()
  static let changed = Notification.Name("ShiftMateShiftAlarmActionChanged")

  private let manager = AlarmManager.shared
  private let replacement_lead: Int64 = 5_000
  private var now: Int64 { Self.epoch(Date()) }

  private func store() throws -> ShiftAlarmStore {
    try ShiftAlarmStore(url: ShiftAlarmStore.file("actions.json"))
  }

  static func epoch(_ date: Date) -> Int64 {
    Int64((date.timeIntervalSince1970 * 1000).rounded())
  }

  static func slot(_ alarm: Alarm) -> ShiftAlarmSlot? {
    guard let schedule = alarm.schedule, case let .fixed(at) = schedule else { return nil }
    return .init(id: alarm.id.uuidString.lowercased(), at: epoch(at))
  }

  func setScope(_ scope: String?, forget: String?) throws {
    let store = try store()
    var state = try store.read()
    guard state.scope != scope || forget != nil else { return }
    state.scope = scope
    if let forget {
      state.registrations = state.registrations.filter { $0.value.group.scope != forget }
      state.cancellations.removeAll { $0.group.scope == forget }
    }
    try store.write(state)
  }

  func schedule(
    _ registration: ShiftAlarmRegistration, legacy_title: String? = nil
  ) async throws {
    let slot = registration.slot
    guard slot.at > now else { throw ShiftAlarmActionError.elapsed }
    guard manager.authorizationState == .authorized else { throw ShiftAlarmActionError.permission }
    guard let id = UUID(uuidString: slot.id) else { throw ShiftAlarmActionError.invalid_arguments }
    let store = try store()
    var state = try store.read()
    guard state.scope == registration.group.scope else { throw ShiftAlarmActionError.scope_changed }
    guard !state.excludes(registration) else { throw ShiftAlarmActionError.suppressed }

    let previous = state.registrations[slot.id]
    let actual = try manager.alarms.first { $0.id == id }
    let backup = previous?.slot == slot ? previous : nil
    if let actual {
      guard slot.at - now > replacement_lead,
            actual.state == .scheduled, Self.slot(actual) == slot,
            backup != nil || legacy_title != nil else { throw ShiftAlarmActionError.replacement_failed }
    }
    state.registrations[slot.id] = registration
    try store.write(state)
    var removed = false
    do {
      if actual != nil {
        guard slot.at - now > replacement_lead else { throw ShiftAlarmActionError.elapsed }
        try manager.cancel(id: id)
        removed = true
      }
      try await register(id, slot: slot, title: registration.title, registration: registration)
    } catch {
      let current = try store.read()
      if current.registrations[slot.id]?.generation == registration.generation {
        if (actual == nil || removed), let observed = try? listed()[slot.id],
           Self.slot(observed) == slot {
          try finishRegistration(registration, id: id, store: store)
          return
        }
        do {
          if removed, slot.at > now, current.scope == registration.group.scope,
             !current.excludes(registration) {
            if try !manager.alarms.contains(where: { $0.id == id }) {
              try await register(
                id, slot: slot, title: backup?.title ?? legacy_title ?? registration.title,
                registration: backup
              )
            }
          }
          var latest = try store.read()
          if latest.registrations[slot.id]?.generation == registration.generation {
            latest.registrations[slot.id] = previous
            try store.write(latest)
          }
        } catch {
          // The pending registration stays available for device-list reconciliation.
        }
      }
      if actual != nil { throw ShiftAlarmActionError.replacement_failed }
      throw error
    }

    try finishRegistration(registration, id: id, store: store)
  }

  private func finishRegistration(
    _ registration: ShiftAlarmRegistration, id: UUID, store: ShiftAlarmStore
  ) throws {
    let slot = registration.slot
    var latest = try store.read()
    if latest.scope != registration.group.scope || latest.excludes(registration) {
      if latest.scope == registration.group.scope {
        try reconcile(&latest, store: store)
        throw ShiftAlarmActionError.suppressed
      }
      if latest.registrations[slot.id]?.generation == registration.generation,
         let actual = try manager.alarms.first(where: { $0.id == id }),
         actual.state == .scheduled, Self.slot(actual) == slot {
        try manager.cancel(id: id)
      }
      throw ShiftAlarmActionError.scope_changed
    }
  }

  private func register(
    _ id: UUID, slot: ShiftAlarmSlot, title: String, registration: ShiftAlarmRegistration?
  ) async throws {
    var button: AlarmButton?
    var intent: (any LiveActivityIntent)?
    if let registration, registration.secondary == .direct,
       registration.index + 1 < registration.group.slots.count {
      button = AlarmButton(text: "남은 알람 모두 끄기", textColor: .white, systemImageName: "bell.slash")
      intent = CancelRemainingShiftAlarmsIntent(registration.reference)
    }
    let attributes = AlarmAttributes<ShiftAlarmMetadata>(
      presentation: AlarmPresentation(alert: makeAlert(title, button: button)),
      tintColor: registration.map { Self.tint($0.color) } ?? Color(uiColor: .systemBlue)
    )
    _ = try await manager.schedule(id: id, configuration: .alarm(
      schedule: .fixed(Date(timeIntervalSince1970: Double(slot.at) / 1000)),
      attributes: attributes,
      stopIntent: registration.map { StopShiftAlarmIntent($0.reference) },
      secondaryIntent: intent,
      sound: .default
    ))
  }

  private static func tint(_ argb: UInt32) -> Color {
    Color(
      red: Double((argb >> 16) & 255) / 255,
      green: Double((argb >> 8) & 255) / 255,
      blue: Double(argb & 255) / 255,
      opacity: Double((argb >> 24) & 255) / 255
    )
  }

  private func makeAlert(_ title: String, button: AlarmButton?) -> AlarmPresentation.Alert {
    let resource = LocalizedStringResource(stringLiteral: title)
    if #available(iOS 26.1, *) {
      return AlarmPresentation.Alert(
        title: resource, secondaryButton: button, secondaryButtonBehavior: button == nil ? nil : .custom
      )
    }
    return makeInitialAlert(resource, button: button)
  }

  @available(iOS, introduced: 26.0, obsoleted: 26.1)
  private func makeInitialAlert(
    _ title: LocalizedStringResource, button: AlarmButton?
  ) -> AlarmPresentation.Alert {
    AlarmPresentation.Alert(
      title: title, stopButton: AlarmButton(text: "중지", textColor: .white, systemImageName: "stop.fill"),
      secondaryButton: button, secondaryButtonBehavior: button == nil ? nil : .custom
    )
  }

  func recordStop(_ reference: ShiftAlarmReference) throws {
    let store = try store()
    var state = try store.read()
    guard let registration = state.registration(reference), registration.slot.at <= now else { return }
    state.registrations[reference.id]?.stop_requested = true
    try store.write(state)
    defer { notify() }
    try reconcile(&state, store: store)
  }

  func cancelRemaining(_ reference: ShiftAlarmReference) throws {
    let store = try store()
    var state = try store.read()
    guard let registration = state.registration(reference), registration.slot.at <= now,
          !registration.invalidated_action else { return }
    state.requestRemaining(registration)
    try store.write(state)
    defer { notify() }
    try reconcile(&state, store: store)
  }

  func action(_ key: ShiftAlarmGroupKey, action: String) throws {
    let store = try store()
    var state = try store.read()
    guard state.scope == key.scope else { throw ShiftAlarmActionError.scope_changed }
    switch action {
    case "cancel":
      guard let group = state.registrations.values.first(where: { $0.group.key == key })?.group,
            group.starts_at > now, !group.is_test else { throw ShiftAlarmActionError.elapsed }
      state.request(group, after: -1)
    case "retry":
      guard state.cancellations.contains(where: { $0.group.key == key }) else {
        throw ShiftAlarmActionError.elapsed
      }
    case "restore":
      guard state.cancellations.contains(where: { $0.group.key == key && $0.group.starts_at > now })
      else { throw ShiftAlarmActionError.elapsed }
      state.restore(key, now: now)
    default:
      throw ShiftAlarmActionError.invalid_arguments
    }
    try store.write(state)
    defer { notify() }
    if action == "cancel" || action == "retry" { try reconcile(&state, store: store) }
  }

  func prune(scope: String, start: String, end: String, work_ids: Set<String>) throws {
    let store = try store()
    var state = try store.read()
    guard state.scope == scope else { throw ShiftAlarmActionError.scope_changed }
    let live = Set(try manager.alarms.map { $0.id.uuidString.lowercased() })
    let previous = state
    state.prune(now: now, live: live) { group in
      group.scope == scope && !group.is_test && group.date >= start && group.date <= end
        && !work_ids.contains(group.work_id)
    }
    if state != previous { try store.write(state) }
  }

  func deviceState(scope: String, retry: Bool) throws -> [String: Any] {
    let store = try store()
    var state = try store.read()
    guard state.scope == scope else { return ["details": [], "excluded": []] }
    if retry { try reconcile(&state, store: store) }
    let now = self.now
    var details: [[String: Any]] = []
    let requests = state.cancellations.filter { $0.group.scope == scope && !$0.group.is_test }

    for registration in state.registrations.values
      where registration.group.scope == scope && !registration.group.is_test {
      let slot = registration.slot
      if registration.stop_requested {
        details.append(detail(
          registration.group, slot: slot, phase: registration.stopped ? "stopped" : "needsCheck"
        ))
      } else if slot.at > now {
        details.append(detail(registration.group, slot: slot, phase: "scheduled"))
      }
    }
    for request in requests {
      for (index, slot) in request.group.slots.enumerated() where index > request.after {
        let phase: String
        if request.confirmed.contains(slot.id) {
          phase = "cancelled"
        } else if request.awaiting_verification.contains(slot.id) {
          phase = "needsCheck"
        } else if slot.at > now {
          phase = "excluded"
        } else {
          continue
        }
        details.removeAll { $0["id"] as? String == slot.id && $0["revision"] as? String == request.group.revision }
        details.append(detail(
          request.group, slot: slot, phase: phase,
          can_restore: request.group.slots.contains { $0.at > now }
        ))
      }
    }
    return [
      "details": details,
      "excluded": requests.map { ["work_id": $0.group.work_id, "revision": $0.group.revision, "after": $0.after] },
    ]
  }

  private func detail(
    _ group: ShiftAlarmGroup, slot: ShiftAlarmSlot, phase: String, can_restore: Bool = false
  ) -> [String: Any] {
    [
      "id": slot.id, "at": slot.at, "work_id": group.work_id, "revision": group.revision,
      "date": group.date, "name": group.name, "start": group.start,
      "phase": phase, "can_restore": can_restore,
    ]
  }

  private func reconcile(_ state: inout ShiftAlarmStore.State, store: ShiftAlarmStore) throws {
    guard let scope = state.scope,
          state.cancellations.contains(where: { $0.group.scope == scope })
          || state.registrations.values.contains(where: {
            $0.group.scope == scope && $0.stop_requested && !$0.stopped
          }) else { return }
    let original = state
    let initial = try listed()
    var stop_attempted: [ShiftAlarmRegistration] = []
    for registration in state.registrations.values
      where registration.group.scope == scope && registration.stop_requested && !registration.stopped {
      let slot = registration.slot
      if let alarm = initial[slot.id] {
        guard Self.slot(alarm) == slot, alarm.state == .alerting else { continue }
        guard registration.explicit_stop else { continue }
        do { try manager.stop(id: alarm.id) } catch { continue }
      }
      stop_attempted.append(registration)
    }

    for index in state.cancellations.indices where state.cancellations[index].group.scope == scope {
      var request = state.cancellations[index]
      for (slot_index, slot) in request.group.slots.enumerated() where slot_index > request.after {
        guard let alarm = initial[slot.id], Self.slot(alarm) == slot,
              state.matches(slot, in: request) else {
          continue
        }
        request.confirmed.remove(slot.id)
        request.awaiting_verification.insert(slot.id)
      }
      state.cancellations[index] = request
    }
    if state != original { try store.write(state) }
    let prepared = state

    for request in state.cancellations where request.group.scope == scope {
      for slot in request.group.slots where request.awaiting_verification.contains(slot.id) {
        guard slot.at > now, let alarm = try listed()[slot.id], Self.slot(alarm) == slot,
              alarm.state == .scheduled,
              state.matches(slot, in: request) else {
          continue
        }
        do { try manager.cancel(id: alarm.id) } catch { continue }
      }
    }
    let final = try listed()
    for registration in stop_attempted where final[registration.slot.id] == nil {
      state.registrations[registration.slot.id]?.stopped = true
    }
    for index in state.cancellations.indices where state.cancellations[index].group.scope == scope {
      var request = state.cancellations[index]
      for slot in request.group.slots where request.awaiting_verification.contains(slot.id) {
        if slot.at > now && final[slot.id] == nil {
          request.awaiting_verification.remove(slot.id)
          request.confirmed.insert(slot.id)
        }
      }
      state.cancellations[index] = request
    }
    if state != prepared { try store.write(state) }
  }

  private func listed() throws -> [String: Alarm] {
    Dictionary(try manager.alarms.map { ($0.id.uuidString.lowercased(), $0) }, uniquingKeysWith: { first, _ in first })
  }

  func testAlarm(scope: String, name: String, color: UInt32, secondary: ShiftAlarmSecondary) async throws {
    let state = try store().read()
    guard state.scope == scope else { throw ShiftAlarmActionError.scope_changed }
    guard manager.authorizationState == .authorized else { throw ShiftAlarmActionError.permission }
    for alarm in try manager.alarms where alarm.id.uuidString.lowercased().hasPrefix(shift_alarm_test_prefix) {
      if alarm.state == .scheduled { try manager.cancel(id: alarm.id) }
    }
    let store = try store()
    var cleaned = state
    cleaned.prune(now: now, live: Set(try listed().keys)) { $0.is_test }
    if cleaned != state { try store.write(cleaned) }
    let clock = now
    let group = ShiftAlarmGroup(
      scope: scope, work_id: "test:\(UUID())", date: "", name: "테스트 · \(name)", start: "",
      starts_at: clock + 120_000, revision: UUID().uuidString,
      slots: [15_000, 45_000].map { delay in
        ShiftAlarmSlot(id: shift_alarm_test_prefix + UUID().uuidString.lowercased().dropFirst(9), at: clock + delay)
      }
    )
    var registered: [String] = []
    do {
      for index in group.slots.indices {
        let registration = ShiftAlarmRegistration(
          group: group, index: index, generation: UUID().uuidString,
          title: "", color: color, secondary: secondary
        )
        try await schedule(registration)
        registered.append(registration.slot.id)
      }
      let actual = try listed()
      guard registered.allSatisfy({ actual[$0]?.state == .scheduled }) else {
        throw ShiftAlarmActionError.elapsed
      }
    } catch {
      for id in group.slots.compactMap({ UUID(uuidString: $0.id) }) {
        if try manager.alarms.contains(where: { $0.id == id && $0.state == .scheduled }) {
          try manager.cancel(id: id)
        }
      }
      throw error
    }
  }

  private func notify() {
    NotificationCenter.default.post(name: Self.changed, object: nil)
  }
}
