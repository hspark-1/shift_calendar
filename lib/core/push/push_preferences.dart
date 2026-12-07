// ignore_for_file: non_constant_identifier_names

/// Account preference from GET or the latest optimistic local intent.
/// Never use OS permission as this value.
class PushPreference {
  final bool push_enabled;
  final DateTime? updated_at;

  const PushPreference({required this.push_enabled, required this.updated_at});

  factory PushPreference.fromResponse(Object? response) {
    if (response is! Map || response['success'] != true) {
      throw const FormatException('Invalid push preference response');
    }
    final data = response['data'];
    if (data is! Map ||
        data['push_enabled'] is! bool ||
        !data.containsKey('updated_at')) {
      throw const FormatException('Invalid push preference fields');
    }
    final raw_date = data['updated_at'];
    DateTime? updated_at;
    if (raw_date != null) {
      // Server returns ISO 8601 UTC via Date.toISOString().
      if (raw_date is! String ||
          !RegExp(
            r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3}Z$',
          ).hasMatch(raw_date)) {
        throw const FormatException('Invalid preference timestamp');
      }
      updated_at = DateTime.tryParse(raw_date);
      if (updated_at == null || updated_at.toIso8601String() != raw_date) {
        throw const FormatException('Invalid preference timestamp');
      }
    }
    return PushPreference(
      push_enabled: data['push_enabled'] as bool,
      updated_at: updated_at,
    );
  }
}

enum PushPreferencePhase { idle, loading, ready, failed, unsupported }

/// Local delivery hint. The server, not this enum, is the authority for FCM.
enum PushPreferenceMode { legacy, unknown, enabled, disabled }

class PushPreferenceState {
  final PushPreferencePhase phase;
  final PushPreference? preference;
  final String? message;

  const PushPreferenceState({
    this.phase = PushPreferencePhase.idle,
    this.preference,
    this.message,
  });

  bool get can_change =>
      (phase == PushPreferencePhase.ready ||
          phase == PushPreferencePhase.loading) &&
      preference != null;

  PushPreferenceMode get mode {
    if (preference?.push_enabled == false) return PushPreferenceMode.disabled;
    if (phase == PushPreferencePhase.unsupported) {
      return PushPreferenceMode.legacy;
    }
    if ((phase == PushPreferencePhase.ready ||
            phase == PushPreferencePhase.loading) &&
        preference?.push_enabled == true) {
      return PushPreferenceMode.enabled;
    }
    return PushPreferenceMode.unknown;
  }
}
