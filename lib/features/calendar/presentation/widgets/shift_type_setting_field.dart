// ignore_for_file: non_constant_identifier_names

import 'package:flutter/cupertino.dart';

import '../../../../core/theme/app_theme.dart';

/// Shared input surface for work times and shift alarm settings.
class ShiftTypeSettingField extends StatelessWidget {
  const ShiftTypeSettingField({
    super.key,
    required this.label,
    required this.value,
    required this.onPressed,
    this.value_key,
    this.detail,
    this.trailing_icon,
  });

  final String label;
  final String value;
  final VoidCallback? onPressed;
  final Key? value_key;
  final String? detail;
  final IconData? trailing_icon;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      minimumSize: const Size(AppTheme.touch_target, 56),
      padding: AppTheme.card_insets,
      color: AppTheme.of(context).surface_color,
      borderRadius: AppTheme.input_border_radius,
      onPressed: onPressed,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTheme.of(context).body_medium.copyWith(
                    color: AppTheme.of(context).on_surface_variant_color,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  value,
                  key: value_key,
                  style: AppTheme.of(
                    context,
                  ).body_large.copyWith(fontWeight: FontWeight.w600),
                ),
                if (detail != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    detail!,
                    style: AppTheme.of(context).body_medium.copyWith(
                      color: AppTheme.of(context).primary_dark_color,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing_icon != null) ...[
            const SizedBox(width: AppTheme.spacing_sm),
            Icon(
              trailing_icon,
              size: 16,
              color: AppTheme.of(context).on_surface_variant_color,
            ),
          ],
        ],
      ),
    );
  }
}
