// ignore_for_file: constant_identifier_names, non_constant_identifier_names

import 'dart:math' as math;

import 'package:flutter/cupertino.dart';

import '../theme/app_theme.dart';

/// 탭 또는 좌우 드래그로 정수 레벨을 선택하는 공용 컨트롤.
/// 공개 정책과 저장 상태는 호출 화면에서 관리한다.
class LevelSelector extends StatelessWidget {
  const LevelSelector({
    super.key,
    required this.value,
    required this.min_level,
    required this.max_level,
    required this.semantic_label,
    required this.on_changed,
  }) : assert(min_level < max_level);

  final int value;
  final int min_level;
  final int max_level;
  final String semantic_label;
  final ValueChanged<int>? on_changed;

  void _selectLevel(int level) {
    if (level != value) on_changed?.call(level);
  }

  @override
  Widget build(BuildContext context) {
    const selector_height = 42.0;
    const selector_padding = 3.0;
    final enabled = on_changed != null;
    final level_count = max_level - min_level + 1;
    final selected_level = value.clamp(min_level, max_level);
    final height = math.max(
      selector_height,
      MediaQuery.textScalerOf(context).scale(14) * 1.2 + 12,
    );

    return Semantics(
      container: true,
      explicitChildNodes: true,
      slider: true,
      enabled: enabled,
      label: semantic_label,
      value: '$selected_level',
      increasedValue: enabled && selected_level < max_level
          ? '${selected_level + 1}'
          : null,
      decreasedValue: enabled && selected_level > min_level
          ? '${selected_level - 1}'
          : null,
      onIncrease: enabled && selected_level < max_level
          ? () => _selectLevel(selected_level + 1)
          : null,
      onDecrease: enabled && selected_level > min_level
          ? () => _selectLevel(selected_level - 1)
          : null,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final inner_width = math.max(
            0.0,
            constraints.maxWidth - selector_padding * 2,
          );
          final segment_width = inner_width / level_count;
          final indicator_left =
              selector_padding + segment_width * (selected_level - min_level);

          void selectFromPosition(Offset position) {
            if (segment_width <= 0) return;
            final index = ((position.dx - selector_padding) / segment_width)
                .floor()
                .clamp(0, level_count - 1);
            _selectLevel(min_level + index);
          }

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTapUp: enabled
                ? (details) => selectFromPosition(details.localPosition)
                : null,
            onHorizontalDragStart: enabled
                ? (details) => selectFromPosition(details.localPosition)
                : null,
            onHorizontalDragUpdate: enabled
                ? (details) => selectFromPosition(details.localPosition)
                : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: selector_padding),
              child: Container(
                height: height,
                decoration: BoxDecoration(
                  color: AppTheme.of(context).surface_container_color,
                  borderRadius: AppTheme.input_border_radius,
                ),
                child: Stack(
                  children: [
                    AnimatedPositioned(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 140),
                      curve: Curves.easeOut,
                      top: selector_padding,
                      bottom: selector_padding,
                      left: indicator_left,
                      width: segment_width,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppTheme.of(context).primary_color,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: selector_padding,
                      ),
                      child: Row(
                        children: [
                          for (
                            int level = min_level;
                            level <= max_level;
                            level++
                          )
                            Expanded(
                              child: Semantics(
                                key: ValueKey(level),
                                excludeSemantics: true,
                                button: true,
                                enabled: enabled,
                                selected: level == selected_level,
                                label: '$semantic_label $level',
                                onTap: enabled
                                    ? () => _selectLevel(level)
                                    : null,
                                child: Center(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      '$level',
                                      style: TextStyle(
                                        color: level == selected_level
                                            ? AppTheme.of(
                                                context,
                                              ).on_primary_color
                                            : AppTheme.of(
                                                context,
                                              ).on_surface_color,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        height: 1.2,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
