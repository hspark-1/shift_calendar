// ignore_for_file: non_constant_identifier_names

import 'dart:collection';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/account_request_scope.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/services/work_shift_service.dart';
import 'picker_sheet_frame.dart';

Future<void> showMonthlyWorkShiftSummary(
  BuildContext context, {
  required DateTime month,
  required String account_id,
}) => showCupertinoModalPopup<void>(
  context: context,
  semanticsDismissible: true,
  builder: (_) =>
      _MonthlyWorkShiftSummarySheet(month: month, account_id: account_id),
);

typedef _CodeCount = ({int days, int? color});
typedef _Summary = ({int total_days, Map<String, _CodeCount> by_code});

class _MonthlyWorkShiftSummarySheet extends ConsumerStatefulWidget {
  const _MonthlyWorkShiftSummarySheet({
    required this.month,
    required this.account_id,
  });

  final DateTime month;
  final String account_id;

  @override
  ConsumerState<_MonthlyWorkShiftSummarySheet> createState() =>
      _MonthlyWorkShiftSummarySheetState();
}

class _MonthlyWorkShiftSummarySheetState
    extends ConsumerState<_MonthlyWorkShiftSummarySheet> {
  late final _request_scope = AccountRequestScope(widget.account_id);
  late Future<_Summary> _request;

  @override
  void initState() {
    super.initState();
    _request = _loadSummary();
  }

  @override
  void dispose() {
    _request_scope.cancel();
    super.dispose();
  }

  Future<_Summary> _loadSummary() async {
    final year = widget.month.year;
    final month = widget.month.month;
    final response = await ref
        .read(workShiftServiceProvider)
        .getWorkShifts(
          startDate: DateTime(year, month),
          endDate: DateTime(year, month + 1, 0),
          request_scope: _request_scope,
        );
    if (!response.success) {
      throw const FormatException('Failed to read work shifts');
    }

    final registered_days = <int>{};
    final by_code = SplayTreeMap<String, _CodeCount>();
    for (final shift in response.data.workShifts) {
      final date = shift.workDate;
      if (date.year != year ||
          date.month != month ||
          !registered_days.add(date.day)) {
        throw const FormatException('Invalid work shift date in month');
      }

      final code = shift.shiftTypeCode;
      final color = shift.shiftTypeColor;
      final previous = by_code[code];
      // 과거 타입과 현재 타입의 색이 다르면 공용 중립 색을 사용한다.
      by_code[code] = previous == null
          ? (days: 1, color: color)
          : (
              days: previous.days + 1,
              color: previous.color == color ? color : null,
            );
    }
    return (total_days: registered_days.length, by_code: by_code);
  }

  @override
  Widget build(BuildContext context) {
    final account = authProvider.select((state) => state.user?.id);
    ref.listen(account, (_, next) {
      if (next == widget.account_id) return;
      _request_scope.cancel();
      final route = ModalRoute.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && route != null && route.isActive) {
          route.navigator?.removeRoute(route);
        }
      });
    });
    if (ref.watch(account) != widget.account_id) {
      return const SizedBox.shrink();
    }

    final theme = AppTheme.of(context);
    final media = MediaQuery.of(context);
    final title_size = theme.heading_small.fontSize!;
    final sheet_height = 392 * media.textScaler.scale(title_size) / title_size;
    void close() => Navigator.of(context).pop();

    return PopScope<void>(
      onPopInvokedWithResult: (did_pop, _) {
        if (did_pop) _request_scope.cancel();
      },
      child: PickerSheetFrame(
        key: ObjectKey(_request),
        key_prefix: 'monthly-work-shift-summary',
        height: sheet_height + media.padding.bottom,
        onDismiss: close,
        body: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppTheme.spacing_md,
            0,
            AppTheme.spacing_md,
            AppTheme.spacing_sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  '${widget.month.year}년 ${widget.month.month}월',
                  style: theme.heading_small,
                ),
              ),
              const SizedBox(height: AppTheme.spacing_md),
              FutureBuilder<_Summary>(
                future: _request,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return Semantics(
                      liveRegion: true,
                      label: '등록 일수를 불러오는 중이에요.',
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: AppTheme.spacing_lg,
                        ),
                        child: Center(child: CupertinoActivityIndicator()),
                      ),
                    );
                  }
                  if (snapshot.hasError) {
                    return Column(
                      children: [
                        _statusMessage(context, '등록 일수를 불러오지 못했어요.'),
                        CupertinoButton(
                          minimumSize: AppTheme.button_min_size,
                          onPressed: () {
                            final retry = _loadSummary();
                            setState(() {
                              _request = retry;
                            });
                          },
                          child: const Text('다시 시도'),
                        ),
                      ],
                    );
                  }
                  final summary = snapshot.requireData;
                  if (summary.total_days == 0) {
                    return _statusMessage(context, '등록된 근무가 없어요.');
                  }
                  return _buildSummary(context, summary);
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
      ),
    );
  }

  Widget _statusMessage(BuildContext context, String message) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTheme.spacing_lg),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: AppTheme.of(context).body_medium,
      ),
    ),
  );

  Widget _buildSummary(BuildContext context, _Summary summary) {
    final theme = AppTheme.of(context);
    final total_color = theme.readableForegroundColor(
      theme.primary_container_color,
      preferred_color: theme.primary_color,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MergeSemantics(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: theme.primary_container_color,
              borderRadius: AppTheme.input_border_radius,
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppTheme.spacing_sm,
              runSpacing: AppTheme.spacing_xs,
              children: [
                Text(
                  '등록된 날짜',
                  style: theme.body_medium.copyWith(color: total_color),
                ),
                Text(
                  '${summary.total_days}일',
                  style: theme.heading_small.copyWith(color: total_color),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppTheme.spacing_xs),
        for (final entry in summary.by_code.entries) ...[
          if (entry.key != summary.by_code.keys.first)
            SizedBox(
              height: 1,
              child: ColoredBox(color: theme.outline_variant_color),
            ),
          _buildCodeRow(context, entry.key, entry.value),
        ],
      ],
    );
  }

  Widget _buildCodeRow(BuildContext context, String code, _CodeCount count) {
    final theme = AppTheme.of(context);
    final color = count.color == null ? null : Color(count.color!);
    final background =
        color?.withValues(alpha: 0.18) ?? theme.surface_container_color;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: 6,
          horizontal: AppTheme.spacing_xs,
        ),
        child: Row(
          children: [
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Container(
                  constraints: const BoxConstraints(minWidth: 40),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.spacing_sm,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius: BorderRadius.circular(AppTheme.radius_md),
                  ),
                  child: Text(
                    code,
                    textAlign: TextAlign.center,
                    style: theme.body_small.copyWith(
                      color: theme.readableForegroundColor(
                        background,
                        preferred_color: color,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppTheme.spacing_sm),
            Text(
              '${count.days}일',
              style: theme.body_medium.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}
