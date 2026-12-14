// ignore_for_file: constant_identifier_names, non_constant_identifier_names

import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/shift_type_info.dart';
import '../providers/shift_types_provider.dart';

/// 근무 유형 선택 버튼 위젯
class ShiftTypeButton extends ConsumerWidget {
  const ShiftTypeButton({
    super.key,
    required this.shift_code,
    this.is_selected = false,
    this.onTap,
  });

  final String shift_code;
  final bool is_selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shiftTypesMap = ref.watch(shiftTypesMapProvider);
    final shiftInfo = shiftTypesMap[shift_code];
    if (shiftInfo == null) return const SizedBox.shrink();

    final color = shiftInfo.color;
    final background_color = is_selected
        ? color.withValues(alpha: 0.2)
        : AppTheme.of(context).surface_color;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: background_color,
          shape: BoxShape.circle,
          border: Border.all(
            color: is_selected
                ? AppTheme.of(
                    context,
                  ).markerBorderColor(color, AppTheme.of(context).surface_color)
                : AppTheme.of(context).control_outline_color,
            width: is_selected ? 2.5 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              shiftInfo.name,
              style: TextStyle(
                fontSize: 13,
                fontWeight: is_selected ? FontWeight.bold : FontWeight.w500,
                color: AppTheme.of(context).readableForegroundColor(
                  background_color,
                  preferred_color: is_selected
                      ? color
                      : AppTheme.of(context).on_surface_color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 근무 유형 버튼 그룹 위젯
class ShiftTypeButtonGroup extends ConsumerWidget {
  const ShiftTypeButtonGroup({
    super.key,
    this.selected_shift,
    required this.onShiftSelected,
  });

  final String? selected_shift;
  final Function(String) onShiftSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shiftTypeOrder = ref.watch(shiftTypeOrderProvider);
    const maxItemsPerRow = 5;
    const buttonWidth = 64.0;

    // 버튼들을 5개씩 나누어서 행으로 구성
    final List<List<String>> rows = [];
    for (int i = 0; i < shiftTypeOrder.length; i += maxItemsPerRow) {
      rows.add(
        shiftTypeOrder.sublist(
          i,
          i + maxItemsPerRow > shiftTypeOrder.length
              ? shiftTypeOrder.length
              : i + maxItemsPerRow,
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        // Container의 padding을 고려한 실제 사용 가능한 너비
        final availableWidth = constraints.maxWidth - 16; // 좌우 padding 8*2

        // 첫 번째 줄의 간격 계산 (spaceEvenly 기준)
        // spaceEvenly는 각 버튼 사이의 간격과 양쪽 여백을 모두 동일하게 만듭니다
        double? firstRowSpacing;
        double? firstRowStartOffset;
        if (rows.isNotEmpty && rows[0].isNotEmpty) {
          final totalButtonWidth = rows[0].length * buttonWidth;
          // spaceEvenly: 양쪽 여백과 버튼 사이 간격이 모두 동일
          // 간격 = (전체 너비 - 버튼 너비 합) / (버튼 개수 + 1)
          firstRowSpacing =
              (availableWidth - totalButtonWidth) / (rows[0].length + 1);
          // 첫 번째 버튼의 시작 위치는 첫 번째 간격만큼
          firstRowStartOffset = firstRowSpacing;
        }

        return Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: rows.asMap().entries.map((entry) {
              final index = entry.key;
              final row = entry.value;
              final isLastRow = index == rows.length - 1;
              final isFirstRow = index == 0;

              return Padding(
                padding: EdgeInsets.only(bottom: isLastRow ? 0 : 8),
                child: Row(
                  mainAxisAlignment: isFirstRow
                      ? MainAxisAlignment.spaceEvenly
                      : MainAxisAlignment.start,
                  children: row.asMap().entries.map((buttonEntry) {
                    final buttonIndex = buttonEntry.key;
                    final code = buttonEntry.value;

                    // 두 번째 줄 이상일 때 첫 번째 줄과 동일한 간격 적용
                    if (!isFirstRow &&
                        firstRowSpacing != null &&
                        firstRowStartOffset != null) {
                      return Padding(
                        padding: EdgeInsets.only(
                          left: buttonIndex == 0
                              ? firstRowStartOffset
                              : firstRowSpacing,
                        ),
                        child: ShiftTypeButton(
                          shift_code: code,
                          is_selected: selected_shift == code,
                          onTap: () => onShiftSelected(code),
                        ),
                      );
                    }

                    return ShiftTypeButton(
                      shift_code: code,
                      is_selected: selected_shift == code,
                      onTap: () => onShiftSelected(code),
                    );
                  }).toList(),
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }
}

/// 메인 캘린더 근무 입력용 반응형 원형 버튼 그리드
class ShiftTypeSelectionGrid extends StatelessWidget {
  const ShiftTypeSelectionGrid({
    super.key,
    required this.shift_types,
    required this.selected_shift,
    required this.onShiftSelected,
  });

  final List<ShiftTypeInfo> shift_types;
  final String? selected_shift;
  final ValueChanged<String> onShiftSelected;

  static const int _max_columns = 5;
  static const double _max_button_size = 64;
  static const double _gap = AppTheme.spacing_sm;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final item_count = shift_types.length;
        if (item_count == 0) {
          return const SizedBox.shrink();
        }

        final columns_that_fit =
            ((constraints.maxWidth + _gap) / (AppTheme.touch_target + _gap))
                .clamp(1, _max_columns)
                .floor();
        final column_count = math.min(item_count, columns_that_fit);
        final row_count = (item_count / column_count).ceil();
        final width_limited_size =
            (constraints.maxWidth - _gap * (column_count - 1)) / column_count;
        final height_limited_size =
            (constraints.maxHeight - _gap * (row_count - 1)) / row_count;
        final button_size = math.max(
          AppTheme.touch_target,
          math.min(
            _max_button_size,
            math.min(width_limited_size, height_limited_size),
          ),
        );

        final grid = Wrap(
          alignment: WrapAlignment.center,
          spacing: _gap,
          runSpacing: _gap,
          children: [
            for (final shift_info in shift_types)
              _ShiftTypeCircleButton(
                shift_info: shift_info,
                size: button_size,
                is_selected: selected_shift == shift_info.code,
                onTap: () => onShiftSelected(shift_info.code),
              ),
          ],
        );
        final grid_height = button_size * row_count + _gap * (row_count - 1);
        return grid_height > constraints.maxHeight + 0.01
            ? SingleChildScrollView(child: Center(child: grid))
            : Center(child: grid);
      },
    );
  }
}

class _ShiftTypeCircleButton extends StatelessWidget {
  const _ShiftTypeCircleButton({
    required this.shift_info,
    required this.size,
    required this.is_selected,
    required this.onTap,
  });

  final ShiftTypeInfo shift_info;
  final double size;
  final bool is_selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = shift_info.color;
    final background_color = is_selected
        ? color.withValues(alpha: 0.16)
        : AppTheme.of(context).surface_color;
    final code_color = AppTheme.of(
      context,
    ).readableForegroundColor(background_color, preferred_color: color);

    return Semantics(
      button: true,
      selected: is_selected,
      label: '${shift_info.name} ${shift_info.code} 근무',
      child: CupertinoButton(
        key: ValueKey('shift_type_${shift_info.code}'),
        minimumSize: AppTheme.button_min_size,
        padding: EdgeInsets.zero,
        borderRadius: BorderRadius.circular(size / 2),
        onPressed: onTap,
        child: AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          width: size,
          height: size,
          padding: const EdgeInsets.all(AppTheme.spacing_sm),
          decoration: BoxDecoration(
            color: background_color,
            shape: BoxShape.circle,
            border: Border.all(
              color: AppTheme.of(context).markerBorderColor(
                is_selected ? color : color.withValues(alpha: 0.48),
                AppTheme.of(context).surface_color,
              ),
              width: is_selected ? 2.5 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    shift_info.code,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: code_color,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 1),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    shift_info.name,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: is_selected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: AppTheme.of(context).on_surface_variant_color,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
