// ignore_for_file: non_constant_identifier_names

import 'package:flutter/cupertino.dart';

import '../../../../core/theme/app_theme.dart';
import 'picker_sheet_frame.dart';
import 'picker_selection_summary.dart';

/// 선행 시간을 시간·분 단위로 표시한다.
String formatElapsedTime(Duration time) =>
    '${time.inHours}시간 ${time.inMinutes.remainder(60)}분';

/// 시작·종료 시각과 선행 시간에 사용하는 공용 하단 시트다.
class TimePickerSheet extends StatefulWidget {
  const TimePickerSheet({
    super.key,
    required this.title,
    required this.initial_time,
    this.selection_hint = '원하는 시간을 선택하세요',
    this.is_elapsed = false,
  });

  final String title;
  final Duration initial_time;
  final String selection_hint;
  final bool is_elapsed;

  @override
  State<TimePickerSheet> createState() => _TimePickerSheetState();
}

class _TimePickerSheetState extends State<TimePickerSheet> {
  late Duration _selected_time;
  int _picker_revision = 0;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _selected_time = widget.is_elapsed
        ? Duration(
            minutes: widget.initial_time.inMinutes.clamp(1, 24 * 60).toInt(),
          )
        : _normalizeTime(widget.initial_time);
  }

  Duration _normalizeTime(Duration time) {
    final total_minutes = time.inMinutes.remainder(24 * 60);
    return Duration(
      hours: total_minutes ~/ 60,
      minutes: total_minutes.remainder(60),
    );
  }

  DateTime _toPickerDateTime(Duration time) {
    return DateTime(
      2026,
      1,
      1,
      time.inHours.remainder(24),
      time.inMinutes.remainder(60),
    );
  }

  void _selectCurrentTime() {
    final now = DateTime.now();
    setState(() {
      _selected_time = Duration(hours: now.hour, minutes: now.minute);
      _picker_revision += 1;
    });
  }

  String _formatTime(Duration time) {
    final hour24 = time.inHours.remainder(24);
    final minute = time.inMinutes.remainder(60).toString().padLeft(2, '0');
    final period = hour24 < 12 ? '오전' : '오후';
    final hour12_value = hour24.remainder(12);
    final hour12 = hour12_value == 0 ? 12 : hour12_value;
    return '$period ${hour12.toString().padLeft(2, '0')}:$minute';
  }

  void _applySelection() {
    if (_closing) return;
    _closing = true;
    Navigator.of(context).pop(_selected_time);
  }

  void _cancel() {
    if (_closing) return;
    _closing = true;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final compact_actions = MediaQuery.textScalerOf(context).scale(16) > 20;
    return PickerSheetFrame(
      key_prefix: widget.is_elapsed ? 'elapsed-time-picker' : 'time-picker',
      height: 520 + MediaQuery.paddingOf(context).bottom,
      onDismiss: _cancel,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.spacing_md,
              AppTheme.spacing_sm,
              AppTheme.spacing_md,
              AppTheme.spacing_sm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: AppTheme.of(context).heading_small,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.is_elapsed && _selected_time == Duration.zero
                            ? '근무 시작보다 최소 1분 일찍 울려야 해요.'
                            : widget.selection_hint,
                        style: AppTheme.of(context).body_small,
                      ),
                    ],
                  ),
                ),
                CupertinoButton(
                  padding: const EdgeInsets.all(8),
                  onPressed: _cancel,
                  child: Icon(
                    CupertinoIcons.xmark,
                    size: 19,
                    color: AppTheme.of(context).on_surface_variant_color,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: AppTheme.page_insets,
            child: PickerSelectionSummary(
              icon: CupertinoIcons.clock,
              value: widget.is_elapsed
                  ? formatElapsedTime(_selected_time)
                  : _formatTime(_selected_time),
              action_label: widget.is_elapsed ? null : '지금',
              onAction: widget.is_elapsed ? null : _selectCurrentTime,
            ),
          ),
          const SizedBox(height: AppTheme.spacing_md),
          Padding(
            padding: AppTheme.page_insets,
            child: Row(
              children: [
                for (final label in [widget.is_elapsed ? '시간' : '시', '분'])
                  Expanded(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: AppTheme.of(
                        context,
                      ).body_small.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 180,
            child: Padding(
              padding: AppTheme.page_insets,
              child: ClipRRect(
                borderRadius: AppTheme.card_border_radius,
                child: ColoredBox(
                  color: AppTheme.of(context).surface_container_low_color,
                  child: widget.is_elapsed
                      ? _ElapsedTimeWheels(
                          value: _selected_time,
                          onChanged: (time) =>
                              setState(() => _selected_time = time),
                        )
                      : CupertinoDatePicker(
                          key: ValueKey(_picker_revision),
                          mode: CupertinoDatePickerMode.time,
                          initialDateTime: _toPickerDateTime(_selected_time),
                          use24hFormat: true,
                          itemExtent: 44,
                          backgroundColor: AppTheme.of(
                            context,
                          ).surface_container_low_color,
                          onDateTimeChanged: (date) {
                            setState(() {
                              _selected_time = Duration(
                                hours: date.hour,
                                minutes: date.minute,
                              );
                            });
                          },
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
      footer: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.spacing_md,
          AppTheme.spacing_md,
          AppTheme.spacing_md,
          AppTheme.spacing_sm,
        ),
        child: Row(
          children: [
            Expanded(
              child: CupertinoButton(
                minimumSize: AppTheme.button_min_size,
                padding: const EdgeInsets.symmetric(
                  vertical: AppTheme.spacing_sm,
                ),
                color: AppTheme.of(context).surface_container_high_color,
                borderRadius: AppTheme.input_border_radius,
                onPressed: _cancel,
                child: Text(
                  '취소',
                  style: TextStyle(
                    color: AppTheme.of(context).on_surface_variant_color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppTheme.spacing_sm),
            Expanded(
              flex: compact_actions ? 1 : 2,
              child: CupertinoButton(
                key: const ValueKey('time-picker-apply'),
                minimumSize: AppTheme.button_min_size,
                padding: const EdgeInsets.symmetric(
                  vertical: AppTheme.spacing_sm,
                ),
                color: AppTheme.of(context).primary_color,
                borderRadius: AppTheme.input_border_radius,
                onPressed: widget.is_elapsed && _selected_time == Duration.zero
                    ? null
                    : _applySelection,
                child: Text(
                  compact_actions ? '적용' : '선택한 시간 적용',
                  semanticsLabel: '선택한 시간 적용',
                  style: TextStyle(
                    color: AppTheme.of(context).on_primary_color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ElapsedTimeWheels extends StatefulWidget {
  const _ElapsedTimeWheels({required this.value, required this.onChanged});

  final Duration value;
  final ValueChanged<Duration> onChanged;

  @override
  State<_ElapsedTimeWheels> createState() => _ElapsedTimeWheelsState();
}

class _ElapsedTimeWheelsState extends State<_ElapsedTimeWheels> {
  late final _hours = FixedExtentScrollController(
    initialItem: widget.value.inHours,
  );
  late final _minutes = FixedExtentScrollController(
    initialItem: widget.value.inMinutes.remainder(60),
  );

  @override
  void dispose() {
    _hours.dispose();
    _minutes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final is_max_hour = widget.value.inHours == 24;
    return Row(
      children: [
        Expanded(
          child: _wheel(
            key: const ValueKey('elapsed-hours-wheel'),
            controller: _hours,
            count: 25,
            unit: '시간',
            onChanged: (hour) {
              if (hour == 24 && _minutes.hasClients) _minutes.jumpToItem(0);
              widget.onChanged(
                Duration(
                  hours: hour,
                  minutes: hour == 24
                      ? 0
                      : widget.value.inMinutes.remainder(60),
                ),
              );
            },
          ),
        ),
        Expanded(
          child: IgnorePointer(
            ignoring: is_max_hour,
            child: ExcludeSemantics(
              excluding: is_max_hour,
              child: _wheel(
                key: const ValueKey('elapsed-minutes-wheel'),
                controller: _minutes,
                count: 60,
                unit: '분',
                onChanged: (minute) {
                  if (widget.value.inHours != 24) {
                    widget.onChanged(
                      Duration(hours: widget.value.inHours, minutes: minute),
                    );
                  }
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _wheel({
    required Key key,
    required FixedExtentScrollController controller,
    required int count,
    required String unit,
    required ValueChanged<int> onChanged,
  }) => CupertinoPicker.builder(
    key: key,
    scrollController: controller,
    itemExtent: 44,
    childCount: count,
    onSelectedItemChanged: onChanged,
    itemBuilder: (context, index) => Center(
      child: Text(
        index.toString().padLeft(2, '0'),
        semanticsLabel: '$index$unit',
        style: AppTheme.of(context).body_large,
      ),
    ),
  );
}

Future<Duration?> showTimePickerSheet({
  required BuildContext context,
  required String title,
  required Duration initial_time,
  String selection_hint = '원하는 시간을 선택하세요',
  bool is_elapsed = false,
}) async {
  final route = CupertinoModalPopupRoute<Duration>(
    barrierDismissible: true,
    builder: (context) => TimePickerSheet(
      title: title,
      initial_time: initial_time,
      selection_hint: selection_hint,
      is_elapsed: is_elapsed,
    ),
  );
  final result = await Navigator.of(context, rootNavigator: true).push(route);
  await route.completed;
  return result;
}
