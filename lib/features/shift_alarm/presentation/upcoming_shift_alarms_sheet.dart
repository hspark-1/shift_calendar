// ignore_for_file: non_constant_identifier_names

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../calendar/presentation/widgets/picker_sheet_frame.dart';
import '../application/shift_alarm_coordinator.dart';
import '../data/shift_alarm_platform.dart';
import '../domain/shift_alarm_schedule.dart';

Future<void> showUpcomingShiftAlarms(BuildContext context) =>
    showCupertinoModalPopup<void>(
      context: context,
      semanticsDismissible: true,
      builder: (_) => const _UpcomingShiftAlarmsSheet(),
    );

class _UpcomingShiftAlarmsSheet extends ConsumerStatefulWidget {
  const _UpcomingShiftAlarmsSheet();

  @override
  ConsumerState<_UpcomingShiftAlarmsSheet> createState() =>
      _UpcomingShiftAlarmsSheetState();
}

class _UpcomingShiftAlarmsSheetState
    extends ConsumerState<_UpcomingShiftAlarmsSheet> {
  late Future<List<ShiftAlarmDetail>> _request;
  bool _working = false;
  String? _action_error;

  @override
  void initState() {
    super.initState();
    _request = _readAlarms();
  }

  Future<List<ShiftAlarmDetail>> _readAlarms() =>
      ref.read(shiftAlarmProvider.notifier).readAlarmDetails();

  @override
  Widget build(BuildContext context) {
    void close() => Navigator.of(context).pop();

    return PickerSheetFrame(
      key_prefix: 'upcoming-shift-alarms',
      height: 420 + MediaQuery.paddingOf(context).bottom,
      onDismiss: close,
      body: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.spacing_md,
          0,
          AppTheme.spacing_md,
          16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                '예약된 출근 알람',
                style: AppTheme.of(context).heading_small,
              ),
            ),
            const SizedBox(height: 16),
            if (_action_error case final message?) _message(message),
            FutureBuilder<List<ShiftAlarmDetail>>(
              future: _request,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: Semantics(
                      label: '예약된 출근 알람 확인 중',
                      child: const CupertinoActivityIndicator(),
                    ),
                  );
                }
                if (snapshot.hasError) return _buildError(snapshot.error);
                return _buildAlarms(snapshot.requireData);
              },
            ),
          ],
        ),
      ),
      footer: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.spacing_md,
          AppTheme.spacing_sm,
          AppTheme.spacing_md,
          AppTheme.spacing_sm,
        ),
        child: SizedBox(
          width: double.infinity,
          child: CupertinoButton.filled(
            minimumSize: AppTheme.button_min_size,
            onPressed: close,
            child: const Text('닫기'),
          ),
        ),
      ),
    );
  }

  Widget _buildAlarms(List<ShiftAlarmDetail> details) {
    if (details.isEmpty) return _message('울릴 알람이 없어요.');
    final grouped = <ShiftAlarmGroupKey?, List<ShiftAlarmDetail>>{};
    for (final detail in details) {
      grouped.putIfAbsent(detail.group, () => []).add(detail);
    }
    final reserved = details
        .where((detail) => detail.phase == ShiftAlarmPhase.scheduled)
        .length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_working) _message('알람을 확인하고 있어요.'),
        _message('총 $reserved개'),
        for (final group in grouped.values) _buildGroup(group),
      ],
    );
  }

  Widget _buildGroup(List<ShiftAlarmDetail> details) {
    final first = details.first;
    final group = first.group;
    final available = details.any(
      (detail) => detail.phase == ShiftAlarmPhase.scheduled,
    );
    final can_restore = details.any((detail) => detail.can_restore);
    final retry = details.any(
      (detail) => detail.phase == ShiftAlarmPhase.needsCheck,
    );
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.of(context).surface_container_low_color,
        borderRadius: AppTheme.input_border_radius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (group != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Semantics(
                header: true,
                child: Text(
                  '${_workDate(first)} · ${first.name}${first.start?.isNotEmpty == true ? ' · ${first.start} 출근' : ''}',
                  style: AppTheme.of(context).heading_small,
                ),
              ),
            ),
          for (final detail in details)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                group == null
                    ? _dateTimeLabel(detail.at.toLocal())
                    : '${_dateTimeLabel(detail.at.toLocal())} · ${_phaseLabel(detail.phase)}',
                style: AppTheme.of(context).body_large,
              ),
            ),
          if (group != null && available && !can_restore)
            _groupButton(group, '남은 알람 모두 끄기', ShiftAlarmAction.cancel),
          if (group != null && can_restore && retry)
            _groupButton(group, '취소 다시 확인', ShiftAlarmAction.retry),
          if (group != null && can_restore)
            _groupButton(group, '이 근무 알람 다시 예약', ShiftAlarmAction.restore),
        ],
      ),
    );
  }

  String _workDate(ShiftAlarmDetail detail) {
    final date = DateTime.tryParse(detail.date ?? '') ?? detail.at.toLocal();
    return '${date.month}월 ${date.day}일';
  }

  String _phaseLabel(ShiftAlarmPhase phase) => switch (phase) {
    ShiftAlarmPhase.scheduled => '예약됨',
    ShiftAlarmPhase.stopped => '중지됨',
    ShiftAlarmPhase.cancelled => '취소됨',
    ShiftAlarmPhase.excluded => '예약 제외',
    ShiftAlarmPhase.needsCheck => '확인 필요',
  };

  Widget _groupButton(
    ShiftAlarmGroupKey group,
    String label,
    ShiftAlarmAction action,
  ) => Align(
    alignment: Alignment.centerLeft,
    child: CupertinoButton(
      minimumSize: AppTheme.button_min_size,
      padding: EdgeInsets.zero,
      onPressed: _working ? null : () => _apply(group, action),
      child: Text(label),
    ),
  );

  Future<void> _apply(ShiftAlarmGroupKey group, ShiftAlarmAction action) async {
    if (_working) return;
    setState(() {
      _working = true;
      _action_error = null;
    });
    try {
      if (action == ShiftAlarmAction.cancel) {
        final confirmed = await showCupertinoDialog<bool>(
          context: context,
          builder: (context) => CupertinoAlertDialog(
            title: const Text('남은 알람을 끌까요?'),
            content: const Text('이 근무의 남은 출근 알람을 취소해요.'),
            actions: [
              CupertinoDialogAction(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('닫기'),
              ),
              CupertinoDialogAction(
                isDestructiveAction: true,
                onPressed: () => Navigator.pop(context, true),
                child: const Text('끄기'),
              ),
            ],
          ),
        );
        if (confirmed != true || !mounted) return;
      }
      await ref.read(shiftAlarmProvider.notifier).applyAction(group, action);
    } catch (_) {
      if (mounted) _action_error = '알람 변경 결과를 확인하지 못했어요.';
    } finally {
      if (mounted) {
        setState(() {
          _working = false;
          _request = _readAlarms();
        });
      }
    }
  }

  Widget _buildError(Object? error) => switch (error) {
    ShiftAlarmReadError.unsupported => _message(
      '출근 알람은 iOS 26 이상에서 사용할 수 있어요.',
    ),
    ShiftAlarmReadError.disabled => _message('이 앱 버전에서 출근 알람 사용을 중지했어요.'),
    ShiftAlarmReadError.permission => _message('알람 권한을 허용한 뒤 확인해 주세요.'),
    _ => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _message('예약된 알람을 확인하지 못했어요.'),
        CupertinoButton(
          minimumSize: AppTheme.button_min_size,
          padding: EdgeInsets.zero,
          onPressed: () {
            final request = _readAlarms();
            setState(() {
              _request = request;
            });
          },
          child: const Text('다시 확인'),
        ),
      ],
    ),
  };

  Widget _message(String message) => Semantics(
    liveRegion: true,
    child: Text(message, style: AppTheme.of(context).body_medium),
  );

  String _dateTimeLabel(DateTime local) =>
      '${local.month}월 ${local.day}일 ${alarmClockText(local)}';
}
