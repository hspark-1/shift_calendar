import Flutter
import UIKit
import XCTest
@testable import Runner

class RunnerTests: XCTestCase {

  func testLaunchConnectsFlutterSceneAndRegistersPlugins() throws {
    let flutter_window = try XCTUnwrap(
      UIApplication.shared.connectedScenes
        .compactMap { $0 as? UIWindowScene }
        .flatMap { $0.windows }
        .first { $0.rootViewController is FlutterViewController }
    )
    XCTAssertTrue(flutter_window.windowScene?.delegate is FlutterSceneDelegate)
    let flutter_controller = try XCTUnwrap(
      flutter_window.rootViewController as? FlutterViewController
    )
    let flutter_engine = try XCTUnwrap(flutter_controller.engine)
    for plugin_name in [
      "SharedPreferencesPlugin",
      "FlutterSecureStorageDarwinPlugin",
      "FLTFirebaseCorePlugin",
      "FLTFirebaseMessagingPlugin",
      "KakaoFlutterSdkCommonPlugin",
      "FlutterNaverLoginPlugin",
      "FLTGoogleSignInPlugin",
      "SignInWithApplePlugin",
    ] {
      XCTAssertTrue(flutter_engine.hasPlugin(plugin_name), "Missing plugin: \(plugin_name)")
    }
  }

  func testAlarmCancellationSurvivesStorageAndOnlyExcludesLaterMatchingSlots() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    let store = ShiftAlarmStore(url: directory.appendingPathComponent("actions.json"))
    let shift = alarmGroup()
    let current = registration(shift, 0)
    let later = registration(shift, 1)
    var state = try store.read()
    state.scope = shift.scope
    state.registrations = [current.slot.id: current, later.slot.id: later]
    state.requestRemaining(current)
    state.requestRemaining(current)
    try store.write(state)

    state = try store.read()
    XCTAssertEqual(state.cancellations.count, 1)
    XCTAssertTrue(state.registrations[current.slot.id]?.explicit_stop == true)
    XCTAssertFalse(state.excludes(current))
    XCTAssertTrue(state.excludes(later))
    XCTAssertFalse(state.excludes(registration(alarmGroup(scope: "other"), 1)))
    XCTAssertFalse(state.excludes(registration(alarmGroup(work: "tomorrow"), 1)))
    let replacement = registration(alarmGroup(revision: "new", slots: shift.slots), 1)
    XCTAssertFalse(state.excludes(replacement))
    state.registrations[later.slot.id] = replacement
    XCTAssertFalse(state.matches(later.slot, in: state.cancellations[0]))
  }

  func testAlarmActionsRejectPreviousRegistrationAndKeepUnverifiedDeletion() {
    let shift = alarmGroup()
    let before = registration(shift, 0)
    let after = registration(shift, 1)
    var state = ShiftAlarmStore.State()
    state.scope = shift.scope
    state.registrations = [before.slot.id: before, after.slot.id: after]
    XCTAssertNil(state.registration(.init(id: before.slot.id, generation: UUID().uuidString)))
    XCTAssertNotNil(state.registration(before.reference))
    state.scope = "other"
    XCTAssertNil(state.registration(before.reference))
    state.scope = shift.scope
    state.requestRemaining(before)
    state.prune(now: before.slot.at, live: [after.slot.id]) { _ in true }
    XCTAssertTrue(state.excludes(after))

    state.restore(shift.key, now: before.slot.at)
    XCTAssertFalse(state.excludes(after))
    // Pending records with a live ID survive deletion; recreate the expired source for this check.
    state.registrations[before.slot.id] = before
    state.requestRemaining(before)
    state.restore(shift.key, now: before.slot.at)
    XCTAssertTrue(state.registration(before.reference)?.invalidated_action == true)
    XCTAssertFalse(state.registration(after.reference)?.invalidated_action == true)
    state.requestRemaining(before)
    state.prune(now: before.slot.at, live: []) { _ in true }
    XCTAssertTrue(state.cancellations.isEmpty)
  }

  func testLegacyOpenAlarmKeepsCancellationWhenDecodedAsDirect() throws {
    let group = alarmGroup()
    let current = registration(group, 0)
    let later = registration(group, 1)
    var before = ShiftAlarmStore.State()
    before.scope = group.scope
    before.registrations[current.slot.id] = current
    before.requestRemaining(current)

    let data = try JSONEncoder().encode(before)
    var legacy = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
    var registrations = try XCTUnwrap(legacy["registrations"] as? [String: [String: Any]])
    registrations[current.slot.id]?["secondary"] = "open"
    legacy["registrations"] = registrations
    legacy["pending"] = ["id": current.slot.id, "generation": current.generation]

    let stored = try JSONSerialization.data(withJSONObject: legacy)
    let updated = try JSONDecoder().decode(ShiftAlarmStore.State.self, from: stored)
    XCTAssertEqual(updated.registration(current.reference)?.secondary, .direct)
    XCTAssertTrue(updated.excludes(later))
    XCTAssertNil(ShiftAlarmSecondary(rawValue: "open"))
  }

  private func alarmGroup(
    scope: String = "owner", work: String = "work", revision: String = "revision",
    slots: [ShiftAlarmSlot]? = nil
  ) -> ShiftAlarmGroup {
    .init(
      scope: scope, work_id: work, date: "2026-11-30", name: "데이", start: "08:00",
      starts_at: 40, revision: revision,
      slots: slots ?? [10, 20, 30].map { .init(id: UUID().uuidString.lowercased(), at: $0) }
    )
  }

  private func registration(_ group: ShiftAlarmGroup, _ index: Int) -> ShiftAlarmRegistration {
    .init(group: group, index: index, generation: UUID().uuidString,
          title: "데이 근무 · 08:00 출근", color: 0xFF0061A4, secondary: .direct)
  }

}
