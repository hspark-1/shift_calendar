import 'dart:convert';

enum AlarmJournalPhase { pending, confirmed, cancelling }

class AlarmJournalEntry {
  const AlarmJournalEntry(this.at, this.signature, this.phase);

  final int at;
  final String signature;
  final AlarmJournalPhase phase;

  AlarmJournalEntry withPhase(AlarmJournalPhase next) =>
      AlarmJournalEntry(at, signature, next);

  Object toJson() => [at, signature, phase.name];
}

class ShiftAlarmJournal {
  ShiftAlarmJournal({this.scope, this.cleanup = false});

  String? scope;
  bool cleanup;
  // ignore: non_constant_identifier_names
  final forgotten_scopes = <String>{};
  final entries = <String, AlarmJournalEntry>{};

  static ShiftAlarmJournal decode(String? payload) {
    if (payload == null) return ShiftAlarmJournal();
    final Object? json;
    try {
      json = jsonDecode(payload);
    } on FormatException {
      return ShiftAlarmJournal();
    }
    if (json case {'version': final int version} when version != 1) {
      throw const FormatException('지원하지 않는 출근 알람 저널 버전');
    }
    if (json case {
      'version': 1,
      'scope': final String? scope,
      'cleanup': final bool cleanup,
      'entries': final Map<String, dynamic> entries,
    }) {
      final journal = ShiftAlarmJournal(scope: scope, cleanup: cleanup);
      if (json['forgotten_scopes'] case final List values) {
        journal.forgotten_scopes.addAll(values.whereType<String>());
      }
      for (final entry in entries.entries) {
        if (entry.value case [
          final int at,
          final String signature,
          final String phase,
        ]) {
          final matches = AlarmJournalPhase.values.where(
            (value) => value.name == phase,
          );
          if (matches.isNotEmpty) {
            journal.entries[entry.key] = AlarmJournalEntry(
              at,
              signature,
              matches.first,
            );
          }
        }
      }
      return journal;
    }
    return ShiftAlarmJournal();
  }

  String encode() => jsonEncode({
    'version': 1,
    'scope': scope,
    'cleanup': cleanup,
    if (forgotten_scopes.isNotEmpty)
      'forgotten_scopes': forgotten_scopes.toList(),
    'entries': entries.map((id, entry) => MapEntry(id, entry.toJson())),
  });
}
