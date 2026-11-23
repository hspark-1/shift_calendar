// ignore_for_file: non_constant_identifier_names

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../application/shift_alarm_coordinator.dart';
import '../data/shift_alarm_platform.dart';
import '../domain/shift_alarm_schedule.dart';

class ShiftAlarmPage extends ConsumerStatefulWidget {
  const ShiftAlarmPage({super.key});

  @override
  ConsumerState<ShiftAlarmPage> createState() => _ShiftAlarmPageState();
}

class _ShiftAlarmPageState extends ConsumerState<ShiftAlarmPage> {
  bool _testing = false;
  String? _action_message;

  Future<void> _runTest() async {
    if (_testing) return;
    setState(() {
      _testing = true;
      _action_message = null;
    });
    final result = await ref.read(shiftAlarmProvider.notifier).testAlarm();
    if (!mounted) return;
    setState(() {
      _testing = false;
      _action_message = switch (result) {
        ShiftAlarmTestResult.scheduled => '등록을 확인했어요. 테스트 알람은 1분 안에 울려요.',
        ShiftAlarmTestResult.permission => '이 기기에서 알람 권한을 허용해 주세요.',
        ShiftAlarmTestResult.limit => '기기의 알람 예약 한도에 도달했어요.',
        ShiftAlarmTestResult.unavailable => '예약 상태를 먼저 확인해 주세요.',
        ShiftAlarmTestResult.failed => '테스트 알람 등록을 확인하지 못했어요.',
      };
    });
  }

  Future<void> _openSettings() async {
    final opened = await ref.read(shiftAlarmProvider.notifier).openSettings();
    if (!opened && mounted) {
      setState(() => _action_message = 'iPhone 설정에서 ShiftMate 알람을 허용해 주세요.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(shiftAlarmProvider);
    final alarms = ref.read(shiftAlarmProvider.notifier);
    final groups = <String, List<ShiftAlarmTarget>>{};
    for (final reservation in state.reservations) {
      groups.putIfAbsent(reservation.shift_type_id, () => []).add(reservation);
    }
    return CupertinoPageScaffold(
      backgroundColor: AppTheme.background_color,
      navigationBar: const CupertinoNavigationBar(
        middle: Text('내 출근 알람', style: AppTheme.heading_small),
      ),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _card([
                  Semantics(
                    header: true,
                    liveRegion: true,
                    child: Text(
                      _statusTitle(state.status),
                      style: AppTheme.heading_medium,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (state.busy || state.status == ShiftAlarmStatus.checking)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Semantics(
                        label: '출근 알람 확인 중',
                        child: const CupertinoActivityIndicator(),
                      ),
                    ),
                  Text(_statusDescription(state), style: AppTheme.body_medium),
                  if (state.supported == true) ...[
                    const SizedBox(height: 16),
                    _detail('알람 권한', _authorizationLabel(state.authorization)),
                    if (state.window_end case final DateTime end)
                      _detail('예약 목표', '${_dateTime(end)}까지'),
                    if (state.checked_at case final DateTime checked)
                      _detail('마지막 확인', _dateTime(checked)),
                    if (state.checked_at != null)
                      _detail('확인한 출근 알람', '${state.reservations.length}개'),
                    if (state.reservations.isNotEmpty)
                      _detail('마지막 예약', _dateTime(state.reservations.last.at)),
                    if (state.first_missing_at case final DateTime missing)
                      _detail('첫 미예약 알람', _dateTime(missing)),
                    if (state.limit_reached)
                      _detail('예약 제한', '기기의 예약 한도에 도달했어요.'),
                    if (state.unresolved_time)
                      _detail('확인할 근무 시간', '시간대 전환으로 시작 시각을 계산할 수 없는 근무가 있어요.'),
                  ],
                ]),
                if (state.supported != false &&
                    state.status != ShiftAlarmStatus.disabled) ...[
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      CupertinoButton(
                        color: AppTheme.primary_color,
                        onPressed: state.busy || _testing ? null : alarms.sync,
                        child: const Text('상태 다시 확인'),
                      ),
                      if (state.supported == true)
                        CupertinoButton(
                          onPressed: state.busy || _testing ? null : _runTest,
                          child: Text(_testing ? '테스트 등록 중…' : '알람 테스트'),
                        ),
                      if (state.authorization == ShiftAlarmAuthorization.denied)
                        CupertinoButton(
                          onPressed: _openSettings,
                          child: const Text('시스템 설정 열기'),
                        ),
                      if (state.authorization ==
                          ShiftAlarmAuthorization.notDetermined)
                        CupertinoButton(
                          onPressed: state.busy || _testing
                              ? null
                              : alarms.requestAuthorization,
                          child: const Text('알람 권한 요청'),
                        ),
                    ],
                  ),
                  if (_action_message case final String message)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(message, style: AppTheme.body_medium),
                      ),
                    ),
                  if (groups.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    const Text('예약된 시간', style: AppTheme.heading_small),
                    for (final group in groups.values)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: _card([
                          Semantics(
                            header: true,
                            child: Text(
                              group.first.name,
                              style: AppTheme.body_large,
                            ),
                          ),
                          for (final item in group)
                            _detail(
                              _dateTime(item.at),
                              '${item.work_start} 출근',
                            ),
                        ]),
                      ),
                  ],
                  const SizedBox(height: 20),
                  Text(
                    '향후 30일의 알람을 확인해요. 이후 근무의 예약을 추가하려면 앱을 열어 주세요.',
                    style: AppTheme.body_medium.copyWith(
                      color: AppTheme.on_surface_variant_color,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _statusTitle(ShiftAlarmStatus status) => switch (status) {
    ShiftAlarmStatus.checking => '예약 확인 중',
    ShiftAlarmStatus.unsupported => '이 기기에서 지원하지 않아요',
    ShiftAlarmStatus.disabled => '출근 알람이 중지됐어요',
    ShiftAlarmStatus.needsCheck => '확인 필요',
    ShiftAlarmStatus.permission => '권한 필요',
    ShiftAlarmStatus.empty => '알람 없음',
    ShiftAlarmStatus.partial => '일부 예약',
    ShiftAlarmStatus.verified => '예약 완료',
  };

  String _statusDescription(ShiftAlarmState state) => switch (state.status) {
    ShiftAlarmStatus.checking => '기기와 근무표의 상태를 확인하고 있어요.',
    ShiftAlarmStatus.unsupported => '출근 알람은 iOS 26 이상에서 사용할 수 있어요.',
    ShiftAlarmStatus.disabled => '이 기기에 남아 있던 출근 알람을 정리했어요.',
    ShiftAlarmStatus.needsCheck => '최신 근무표 또는 기기 예약을 확인하지 못했어요.',
    ShiftAlarmStatus.permission => '이 기기에서 출근 알람을 울리려면 알람 권한을 허용해 주세요.',
    ShiftAlarmStatus.empty => '현재 예약할 출근 알람이 없어요.',
    ShiftAlarmStatus.partial => '일부 근무의 알람이 예약되지 않았어요.',
    ShiftAlarmStatus.verified => '기간 안에 필요한 알람이 기기에 등록돼 있어요.',
  };

  String _authorizationLabel(ShiftAlarmAuthorization authorization) =>
      switch (authorization) {
        ShiftAlarmAuthorization.unknown => '확인 필요',
        ShiftAlarmAuthorization.notDetermined => '요청 전',
        ShiftAlarmAuthorization.denied => '허용 안 함',
        ShiftAlarmAuthorization.authorized => '허용됨',
      };

  String _dateTime(DateTime time) {
    final local = time.toLocal();
    return '${local.month}월 ${local.day}일 ${alarmClockText(local)}';
  }

  Widget _card(List<Widget> children) => Container(
    decoration: AppTheme.cardDecoration(radius: 16),
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );

  Widget _detail(String title, String value) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Wrap(
      spacing: 8,
      runSpacing: 2,
      children: [
        Text(title, style: AppTheme.body_medium),
        Text(
          value,
          style: AppTheme.body_medium.copyWith(
            color: AppTheme.on_surface_variant_color,
          ),
        ),
      ],
    ),
  );
}
