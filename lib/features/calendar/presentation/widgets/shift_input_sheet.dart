// ignore_for_file: non_constant_identifier_names

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../providers/shift_types_provider.dart';
import 'shift_badge.dart';
import 'shift_type_button.dart';

/// 근무 입력 바텀시트 (연속 입력 지원)
class ShiftInputSheet extends ConsumerStatefulWidget {
  const ShiftInputSheet({
    super.key,
    required this.initial_date,
    required this.schedules,
    required this.onScheduleUpdated,
    required this.onSelectedDateChanged,
  });

  final DateTime initial_date;
  final Map<DateTime, String> schedules;
  final Function(Map<DateTime, String>) onScheduleUpdated;
  final Function(DateTime) onSelectedDateChanged;

  @override
  ConsumerState<ShiftInputSheet> createState() => _ShiftInputSheetState();
}

class _ShiftInputSheetState extends ConsumerState<ShiftInputSheet> {
  late DateTime _current_date;
  late Map<DateTime, String> _local_schedules;

  @override
  void initState() {
    super.initState();
    _current_date = widget.initial_date;
    _local_schedules = Map.from(widget.schedules);
  }

  /// 날짜 정규화 (시간 제거)
  DateTime _normalizeDate(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  /// 현재 날짜의 근무 유형 반환
  String? _getCurrentShift() {
    return _local_schedules[_normalizeDate(_current_date)];
  }

  /// 근무 유형 선택 처리
  void _onShiftSelected(String shiftCode) {
    setState(() {
      _local_schedules[_normalizeDate(_current_date)] = shiftCode;
    });

    // 부모 위젯에 업데이트 알림
    widget.onScheduleUpdated(_local_schedules);

    // 다음 날로 이동
    _moveToNextDay();
  }

  /// 다음 날로 이동
  void _moveToNextDay() {
    final nextDay = _current_date.add(const Duration(days: 1));
    setState(() {
      _current_date = nextDay;
    });
    widget.onSelectedDateChanged(nextDay);
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('yyyy.MM.dd', 'ko_KR');
    final currentShift = _getCurrentShift();
    final shiftTypesMap = ref.watch(shiftTypesMapProvider);
    final shiftInfo = currentShift != null ? shiftTypesMap[currentShift] : null;

    return Container(
      height: 320,
      decoration: BoxDecoration(
        color: AppTheme.of(context).elevated_surface_color,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTheme.card_radius),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            // 헤더
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: AppTheme.of(context).outline_variant_color,
                    width: 0.5,
                  ),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('근무 추가', style: AppTheme.of(context).heading_small),
                  CupertinoButton(
                    minimumSize: AppTheme.button_min_size,
                    padding: EdgeInsets.zero,
                    onPressed: () => Navigator.pop(context),
                    child: const Text(
                      '완료',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            // 선택된 날짜 정보
            Container(
              margin: const EdgeInsets.all(16),
              padding: AppTheme.card_insets,
              decoration: AppTheme.of(
                context,
              ).cardDecoration(radius: AppTheme.input_radius),
              child: Row(
                children: [
                  Text(
                    dateFormat.format(_current_date),
                    style: AppTheme.of(context).heading_small,
                  ),
                  const SizedBox(width: AppTheme.spacing_sm),
                  if (currentShift != null && shiftInfo != null) ...[
                    ShiftBadge(
                      shift_type: currentShift,
                      size: 20,
                      show_label: true,
                    ),
                    const Spacer(),
                    Text(
                      shiftInfo.timeDisplay,
                      style: AppTheme.of(context).body_small.copyWith(
                        color: AppTheme.of(context).on_surface_variant_color,
                      ),
                    ),
                  ] else ...[
                    const Spacer(),
                    Text(
                      '근무를 선택하세요',
                      style: AppTheme.of(context).body_medium.copyWith(
                        color: AppTheme.of(context).on_surface_variant_color,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            // 근무 유형 선택 버튼
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    ShiftTypeButtonGroup(
                      selected_shift: currentShift,
                      onShiftSelected: _onShiftSelected,
                    ),
                    const Spacer(),
                    Text(
                      '버튼을 누르면 다음 날로 자동 이동합니다',
                      style: AppTheme.of(context).body_small.copyWith(
                        color: AppTheme.of(context).on_surface_variant_color,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
