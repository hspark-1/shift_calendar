// ignore_for_file: non_constant_identifier_names

import 'package:flutter/cupertino.dart';

import '../../../core/theme/app_theme.dart';
import '../../calendar/presentation/widgets/shift_type_setting_field.dart';
import '../../calendar/presentation/widgets/time_picker_sheet.dart';
import '../application/shift_alarm_coordinator.dart';
import '../domain/shift_alarm_schedule.dart';
import '../domain/shift_alarm_settings.dart';

class ShiftAlarmFormSection extends StatelessWidget {
  const ShiftAlarmFormSection({
    super.key,
    required this.state,
    required this.settings,
    required this.can_edit,
    required this.onChanged,
    this.start,
    this.error,
    this.on_test,
    this.test_message,
  });

  final ShiftAlarmState state;
  final ShiftAlarmSettings settings;
  final bool can_edit;
  final Duration? start;
  final String? error;
  final ValueChanged<ShiftAlarmSettings> onChanged;
  final VoidCallback? on_test;
  final String? test_message;

  @override
  Widget build(BuildContext context) {
    final preview_start = start;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '출근 알람',
                style: AppTheme.of(
                  context,
                ).body_large.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 12),
            Semantics(
              label: '출근 알람 사용',
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 51, minHeight: 44),
                child: CupertinoSwitch(
                  key: const Key('shift_alarm_enabled'),
                  value: settings.enabled,
                  activeTrackColor: AppTheme.of(context).primary_color,
                  onChanged:
                      can_edit && (preview_start != null || settings.enabled)
                      ? (enabled) =>
                            onChanged(settings.copyWith(enabled: enabled))
                      : null,
                ),
              ),
            ),
          ],
        ),
        if (state.supported == false)
          _note(context, '출근 알람은 iOS 26 이상에서 사용할 수 있어요.')
        else if (state.status == ShiftAlarmStatus.disabled)
          _note(context, '이 앱 버전에서 출근 알람 사용을 중지했어요.')
        else if (!can_edit)
          _note(
            context,
            state.busy ? '알람 설정을 확인 중이에요.' : '출근 알람 설정을 확인할 수 없어요.',
          )
        else if (preview_start == null)
          _note(context, '근무 시작 시간을 먼저 지정해 주세요.'),
        if (settings.enabled) ...[
          const SizedBox(height: AppTheme.spacing_sm),
          ShiftTypeSettingField(
            key: const Key('shift-alarm-lead-time'),
            label: '첫 알람',
            value:
                '${formatElapsedTime(Duration(minutes: settings.minutes_before))} 전',
            onPressed: can_edit ? () => _selectLeadTime(context) : null,
          ),
          const SizedBox(height: AppTheme.spacing_sm),
          ShiftTypeSettingField(
            key: const Key('shift-alarm-total-count'),
            label: '반복 횟수',
            value: _repeatLabel(settings.repeat_count),
            trailing_icon: CupertinoIcons.chevron_down,
            onPressed: can_edit ? () => _selectCount(context) : null,
          ),
          if (settings.repeat_count > 1) ...[
            const SizedBox(height: AppTheme.spacing_sm),
            ShiftTypeSettingField(
              key: const Key('shift-alarm-repeat-interval'),
              label: '반복 간격',
              value: '${settings.repeat_interval_minutes}분',
              trailing_icon: CupertinoIcons.chevron_down,
              onPressed: can_edit ? () => _selectInterval(context) : null,
            ),
          ],
          if (preview_start != null && settings.is_valid) ...[
            const SizedBox(height: AppTheme.spacing_sm),
            _buildPreview(context, preview_start),
          ],
        ],
        // if (state.supported == true &&
        //     state.status != ShiftAlarmStatus.disabled) ...[
        //   const SizedBox(height: 8),
        //   _note(
        //     context,
        //     '중지는 지금 울리는 알람만 꺼요. 미루기 없이 각 회차가 울리며 같은 근무의 남은 알람은 한꺼번에 끌 수 있어요.',
        //   ),
        //   if (on_test != null || test_message != null)
        //     Align(
        //       alignment: Alignment.centerLeft,
        //       child: CupertinoButton(
        //         minimumSize: const Size(44, 44),
        //         padding: EdgeInsets.zero,
        //         onPressed: on_test,
        //         child: const Text('테스트 알람'),
        //       ),
        //     ),
        //   if (test_message case final message?)
        //     Semantics(liveRegion: true, child: _note(context, message)),
        // ],
        if (error != null || (settings.enabled && !settings.is_valid))
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Semantics(
              liveRegion: true,
              child: Text(
                error ?? '마지막 알람이 근무 시작 전에 울리도록 시간을 조정해 주세요.',
                style: AppTheme.of(context).body_medium.copyWith(
                  color: AppTheme.of(context).accent_red_color,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _selectLeadTime(BuildContext context) async {
    final selected = await showTimePickerSheet(
      context: context,
      title: '첫 알람 시간',
      selection_hint: '근무 시작보다 얼마나 일찍 울릴지 선택하세요.',
      initial_time: Duration(minutes: settings.minutes_before),
      is_elapsed: true,
    );
    if (selected == null || !context.mounted) return;
    onChanged(settings.copyWith(minutes_before: selected.inMinutes));
  }

  static String _repeatLabel(int count) => count == 1 ? '없음' : '${count - 1}회';

  Future<void> _selectCount(BuildContext context) async {
    final selected = await _select(
      context,
      title: '반복 횟수',
      message: '첫 알람 뒤에 추가로 울리는 횟수예요.',
      current: settings.repeat_count,
      maximum: ShiftAlarmSettings.max_repeats,
      label: _repeatLabel,
    );
    if (selected == null || !context.mounted) return;
    onChanged(settings.copyWith(repeat_count: selected));
  }

  Future<void> _selectInterval(BuildContext context) async {
    final selected = await _select(
      context,
      title: '반복 간격',
      current: settings.repeat_interval_minutes,
      maximum: 10,
      label: (value) => '$value분',
    );
    if (selected == null || !context.mounted) return;
    onChanged(settings.copyWith(repeat_interval_minutes: selected));
  }

  Future<int?> _select(
    BuildContext context, {
    required String title,
    required int current,
    required int maximum,
    required String Function(int) label,
    String? message,
  }) => showCupertinoModalPopup<int>(
    context: context,
    builder: (popup_context) => CupertinoActionSheet(
      title: Text(title),
      message: message == null ? null : Text(message),
      actions: [
        for (var value = 1; value <= maximum; value++)
          CupertinoActionSheetAction(
            isDefaultAction: value == current,
            onPressed: () => Navigator.of(popup_context).pop(value),
            child: Semantics(
              selected: value == current,
              child: Text(label(value)),
            ),
          ),
      ],
      cancelButton: CupertinoActionSheetAction(
        onPressed: () => Navigator.of(popup_context).pop(),
        child: const Text('취소'),
      ),
    ),
  );

  Widget _buildPreview(BuildContext context, Duration start) {
    final theme = AppTheme.of(context);
    final day = DateTime.utc(2000, 1, 2);
    final times = settings.offsets
        .map((offset) => day.add(start + offset))
        .toList();
    return Container(
      key: const Key('shift-alarm-preview'),
      padding: AppTheme.card_insets,
      decoration: BoxDecoration(
        color: theme.surface_container_color,
        borderRadius: AppTheme.input_border_radius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '예상 알람 시간',
            style: theme.body_medium.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppTheme.spacing_xs),
          for (final (index, time) in times.indexed) ...[
            if (index > 0)
              SizedBox(
                height: 1,
                child: ColoredBox(color: theme.outline_variant_color),
              ),
            MergeSemantics(
              key: ValueKey('shift-alarm-preview-time-$index'),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: AppTheme.spacing_sm,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _note(
                        context,
                        index == 0 ? '첫 알람' : '${index + 1}번째',
                      ),
                    ),
                    const SizedBox(width: AppTheme.spacing_sm),
                    Expanded(
                      child: Text(
                        '${time.isBefore(day) ? '전날 ' : ''}${alarmClockText(time)}',
                        textAlign: TextAlign.end,
                        style: theme.body_large.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _note(BuildContext context, String message) => Text(
    message,
    style: AppTheme.of(context).body_medium.copyWith(
      color: AppTheme.of(context).on_surface_variant_color,
    ),
  );
}
