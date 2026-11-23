// ignore_for_file: non_constant_identifier_names

import 'package:flutter/cupertino.dart';

import '../../../core/theme/app_theme.dart';
import '../application/shift_alarm_coordinator.dart';
import '../data/shift_alarm_platform.dart';
import '../domain/shift_alarm_schedule.dart';
import '../domain/shift_alarm_settings.dart';

class ShiftAlarmFormSection extends StatelessWidget {
  const ShiftAlarmFormSection({
    super.key,
    required this.state,
    required this.settings,
    required this.can_edit,
    required this.has_start,
    required this.onChanged,
    required this.onRequestAuthorization,
    required this.onOpenSettings,
    this.start,
    this.error,
  });

  final ShiftAlarmState state;
  final ShiftAlarmSettings settings;
  final bool can_edit;
  final bool has_start;
  final Duration? start;
  final String? error;
  final ValueChanged<ShiftAlarmSettings> onChanged;
  final VoidCallback? onRequestAuthorization;
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final editable_details = can_edit && settings.enabled;
    final preview_start = start;
    return Container(
      decoration: AppTheme.cardDecoration(radius: 16),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text('출근 알람', style: AppTheme.body_large)),
              CupertinoButton(
                minimumSize: const Size(44, 44),
                padding: EdgeInsets.zero,
                onPressed: () => _showHelp(context),
                child: Semantics(
                  label: '출근 알람 설정 도움말',
                  child: const ExcludeSemantics(
                    child: Icon(CupertinoIcons.question_circle),
                  ),
                ),
              ),
              Semantics(
                label: '출근 알람 사용',
                child: CupertinoSwitch(
                  key: const Key('shift_alarm_enabled'),
                  value: settings.enabled,
                  onChanged: can_edit && (has_start || settings.enabled)
                      ? (enabled) {
                          onChanged(
                            ShiftAlarmSettings(
                              enabled: enabled,
                              minutes_before: settings.minutes_before,
                              repeat_interval_minutes:
                                  settings.repeat_interval_minutes,
                              repeat_count: settings.repeat_count,
                            ),
                          );
                          if (enabled &&
                              state.authorization ==
                                  ShiftAlarmAuthorization.notDetermined) {
                            onRequestAuthorization?.call();
                          }
                        }
                      : null,
                ),
              ),
            ],
          ),
          if (state.supported == false)
            _note('출근 알람은 iOS 26 이상에서 사용할 수 있어요.')
          else if (state.status == ShiftAlarmStatus.disabled)
            _note('이 앱 버전에서 출근 알람 사용을 중지했어요.')
          else if (!can_edit)
            _note(state.busy ? '알람 설정 지원 여부를 확인 중이에요.' : '출근 알람 설정을 확인할 수 없어요.')
          else ...[
            if (!has_start)
              _note(
                settings.enabled
                    ? '시작 시간이 없는 근무는 예약되지 않아요.'
                    : '근무 시작 시간을 먼저 지정해 주세요.',
              ),
            if (settings.enabled &&
                state.authorization == ShiftAlarmAuthorization.denied)
              Align(
                alignment: Alignment.centerLeft,
                child: CupertinoButton(
                  onPressed: onOpenSettings,
                  padding: EdgeInsets.zero,
                  child: const Text('시스템 설정에서 알람 허용'),
                ),
              ),
          ],
          if (settings.enabled) ...[
            _numberRow(
              context,
              '근무 시작 몇 분 전',
              settings.minutes_before,
              '분 전',
              ShiftAlarmSettings.max_minutes,
              editable_details,
              (value) => onChanged(
                ShiftAlarmSettings(
                  enabled: settings.enabled,
                  minutes_before: value,
                  repeat_interval_minutes: settings.repeat_interval_minutes,
                  repeat_count: settings.repeat_count,
                ),
              ),
            ),
            _numberRow(
              context,
              '반복 간격',
              settings.repeat_interval_minutes,
              '분마다',
              ShiftAlarmSettings.max_minutes,
              editable_details && settings.repeat_count > 1,
              (value) => onChanged(
                ShiftAlarmSettings(
                  enabled: settings.enabled,
                  minutes_before: settings.minutes_before,
                  repeat_interval_minutes: value,
                  repeat_count: settings.repeat_count,
                ),
              ),
            ),
            _numberRow(
              context,
              '반복 횟수',
              settings.repeat_count,
              '회',
              ShiftAlarmSettings.max_repeats,
              editable_details,
              (value) => onChanged(
                ShiftAlarmSettings(
                  enabled: settings.enabled,
                  minutes_before: settings.minutes_before,
                  repeat_interval_minutes: settings.repeat_interval_minutes,
                  repeat_count: value,
                ),
              ),
            ),
            if (preview_start != null && settings.is_valid) ...[
              const SizedBox(height: 8),
              Text('예상 알람 시간', style: AppTheme.body_medium),
              const SizedBox(height: 4),
              _note(_preview(preview_start)),
            ],
          ],
          if (error != null || (settings.enabled && !settings.is_valid))
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  error ?? '마지막 알람은 근무 시작 전이어야 해요.',
                  style: AppTheme.body_small.copyWith(
                    color: AppTheme.error_text_color,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _preview(Duration start) {
    final day = DateTime.utc(2000, 1, 2);
    return settings.offsets
        .map((offset) {
          final at = day.add(start + offset);
          final prefix = at.isBefore(day) ? '전날 ' : '';
          return '$prefix${alarmClockText(at)}';
        })
        .join(' / ');
  }

  Widget _note(String message) => Text(
    message,
    style: AppTheme.body_medium.copyWith(
      color: AppTheme.on_surface_variant_color,
    ),
  );

  Widget _numberRow(
    BuildContext context,
    String label,
    int value,
    String suffix,
    int maximum,
    bool enabled,
    ValueChanged<int> onSelected,
  ) => CupertinoButton(
    onPressed: !enabled
        ? null
        : () async {
            final selected = await showCupertinoModalPopup<int>(
              context: context,
              builder: (_) => _AlarmNumberPicker(
                label: label,
                value: value,
                suffix: suffix,
                maximum: maximum,
              ),
            );
            if (selected != null && context.mounted) onSelected(selected);
          },
    padding: EdgeInsets.zero,
    minimumSize: const Size(44, 52),
    child: Row(
      children: [
        Expanded(child: Text(label, style: AppTheme.body_medium)),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            '$value$suffix',
            textAlign: TextAlign.end,
            style: AppTheme.body_medium.copyWith(
              color: enabled
                  ? AppTheme.primary_dark_color
                  : AppTheme.on_surface_variant_color,
            ),
          ),
        ),
      ],
    ),
  );

  Future<void> _showHelp(BuildContext context) => showCupertinoDialog<void>(
    context: context,
    builder: (dialog_context) => CupertinoAlertDialog(
      title: const Text('출근 알람 설정'),
      content: const Text(
        '처음 울릴 시각은 근무 시작 몇 분 전인지 정해요. '
        '반복 횟수에는 첫 알람을 포함해요.\n\n'
        '08:30에 출근할 때 30분 전부터 5분마다 3회로 설정하면 '
        '08:00, 08:05, 08:10에 각각 울려요.',
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.pop(dialog_context),
          child: const Text('확인'),
        ),
      ],
    ),
  );
}

class _AlarmNumberPicker extends StatefulWidget {
  const _AlarmNumberPicker({
    required this.label,
    required this.value,
    required this.suffix,
    required this.maximum,
  });

  final String label;
  final int value;
  final String suffix;
  final int maximum;

  @override
  State<_AlarmNumberPicker> createState() => _AlarmNumberPickerState();
}

class _AlarmNumberPickerState extends State<_AlarmNumberPicker> {
  late final _controller = FixedExtentScrollController(
    initialItem: widget.value - 1,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CupertinoPopupSurface(
    child: SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, constraints) => ConstrainedBox(
          constraints: BoxConstraints(maxHeight: constraints.maxHeight),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Text(widget.label, style: AppTheme.heading_small),
              ),
              Flexible(
                child: SizedBox(
                  height: 160,
                  child: CupertinoPicker.builder(
                    scrollController: _controller,
                    itemExtent: 46,
                    childCount: widget.maximum,
                    onSelectedItemChanged: (_) {},
                    itemBuilder: (_, index) => Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('${index + 1}${widget.suffix}'),
                      ),
                    ),
                  ),
                ),
              ),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 16,
                children: [
                  CupertinoButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('취소'),
                  ),
                  CupertinoButton(
                    onPressed: () =>
                        Navigator.pop(context, _controller.selectedItem + 1),
                    child: const Text('적용'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
