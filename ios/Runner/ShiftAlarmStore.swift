import Foundation

struct ShiftAlarmSlot: Codable, Equatable {
  let id: String
  let at: Int64
}

struct ShiftAlarmGroupKey: Codable, Equatable {
  let scope: String
  let work_id: String
  let revision: String
}

struct ShiftAlarmGroup: Codable, Equatable {
  let scope: String
  let work_id: String
  let date: String
  let name: String
  let start: String
  let starts_at: Int64
  let revision: String
  let slots: [ShiftAlarmSlot]

  var key: ShiftAlarmGroupKey {
    ShiftAlarmGroupKey(scope: scope, work_id: work_id, revision: revision)
  }

  var is_test: Bool { work_id.hasPrefix("test:") }

  var isValid: Bool {
    !scope.isEmpty && !work_id.isEmpty && !revision.isEmpty && !name.isEmpty
      && (1...5).contains(slots.count)
      && Set(slots.map(\.id)).count == slots.count
      && slots.allSatisfy { UUID(uuidString: $0.id) != nil && $0.at < starts_at }
      && zip(slots, slots.dropFirst()).allSatisfy { $0.at < $1.at }
  }
}

struct ShiftAlarmReference: Codable, Equatable {
  let id: String
  let generation: String
}

enum ShiftAlarmSecondary: String, Codable {
  case direct, off

  init(from decoder: Decoder) throws {
    let value = try decoder.singleValueContainer()
    let stored = try value.decode(String.self)
    if stored == "open" {
      self = .direct
    } else if let secondary = Self(rawValue: stored) {
      self = secondary
    } else {
      throw DecodingError.dataCorruptedError(in: value, debugDescription: "Unknown alarm action")
    }
  }
}

struct ShiftAlarmRegistration: Codable, Equatable {
  let group: ShiftAlarmGroup
  let index: Int
  let generation: String
  let title: String
  let color: UInt32
  let secondary: ShiftAlarmSecondary
  var stop_requested = false
  var explicit_stop = false
  var stopped = false
  var invalidated_action = false

  var slot: ShiftAlarmSlot { group.slots[index] }
  var reference: ShiftAlarmReference { .init(id: slot.id, generation: generation) }
}

struct ShiftAlarmCancellation: Codable, Equatable {
  var group: ShiftAlarmGroup
  var after: Int
  var awaiting_verification: Set<String> = []
  var confirmed: Set<String> = []

  func excludes(_ registration: ShiftAlarmRegistration) -> Bool {
    group.key == registration.group.key && registration.index > after
  }
}

struct ShiftAlarmStore {
  struct State: Codable, Equatable {
    var version = 1
    var scope: String?
    var registrations: [String: ShiftAlarmRegistration] = [:]
    var cancellations: [ShiftAlarmCancellation] = []

    func registration(_ reference: ShiftAlarmReference) -> ShiftAlarmRegistration? {
      guard let registration = registrations[reference.id],
            registration.generation == reference.generation,
            registration.group.scope == scope else { return nil }
      return registration
    }

    func excludes(_ registration: ShiftAlarmRegistration) -> Bool {
      cancellations.contains { $0.excludes(registration) }
    }

    func matches(_ slot: ShiftAlarmSlot, in request: ShiftAlarmCancellation) -> Bool {
      guard let registration = registrations[slot.id] else { return true }
      return registration.slot == slot && registration.group.key == request.group.key
    }

    mutating func request(
      _ group: ShiftAlarmGroup, after index: Int
    ) {
      if let existing = cancellations.firstIndex(where: { $0.group.key == group.key }) {
        cancellations[existing].after = min(cancellations[existing].after, index)
        cancellations[existing].group = group
      } else {
        cancellations.append(.init(group: group, after: index))
      }
    }

    mutating func requestRemaining(_ registration: ShiftAlarmRegistration) {
      request(registration.group, after: registration.index)
      registrations[registration.slot.id]?.stop_requested = true
      registrations[registration.slot.id]?.explicit_stop = true
    }

    mutating func restore(_ key: ShiftAlarmGroupKey, now: Int64) {
      cancellations.removeAll { $0.group.key == key }
      for id in registrations.keys {
        guard let registration = registrations[id],
              registration.group.key == key, registration.slot.at <= now else { continue }
        registrations[id]?.invalidated_action = true
      }
    }

    mutating func prune(now: Int64, live: Set<String>, removing remove: (ShiftAlarmGroup) -> Bool) {
      cancellations.removeAll { request in
        (request.group.starts_at <= now || remove(request.group))
          && request.group.slots.allSatisfy { !live.contains($0.id) }
      }
      registrations = registrations.filter { id, value in
        live.contains(id) || (value.group.starts_at > now && !remove(value.group))
      }
    }
  }

  let url: URL

  static func file(_ name: String) throws -> URL {
    let base = try FileManager.default.url(
      for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
    )
    var directory = base.appendingPathComponent("ShiftAlarm", isDirectory: true)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    var values = URLResourceValues()
    values.isExcludedFromBackup = true
    try directory.setResourceValues(values)
    return directory.appendingPathComponent(name, isDirectory: false)
  }

  func read() throws -> State {
    do {
      let state = try JSONDecoder().decode(State.self, from: Data(contentsOf: url))
      guard state.version == 1,
            state.registrations.allSatisfy({ id, value in
              value.group.isValid && value.group.slots.indices.contains(value.index)
                && id == value.slot.id
            }),
            state.cancellations.allSatisfy({ $0.group.isValid }) else {
        throw CocoaError(.fileReadCorruptFile)
      }
      return state
    } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
      return State()
    }
  }

  func write(_ state: State) throws {
    try JSONEncoder().encode(state).write(
      to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication]
    )
  }
}
