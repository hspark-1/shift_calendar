// ignore_for_file: non_constant_identifier_names

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/account_request_scope.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../calendar/application/calendar_range_state.dart';
import '../../../calendar/data/models/event_api_model.dart'
    show normalizeCalendarDate;
import '../../../calendar/data/services/work_shift_service.dart';

typedef FriendWorkShiftComparisonKey = ({String account_id, Object screen});
typedef FriendWorkShiftViewport = ({
  DateTime focused_month,
  DateTime first_month,
  DateTime last_month,
  DateTime? selected_month,
});

final friendWorkShiftComparisonProvider = StateNotifierProvider.autoDispose
    .family<
      FriendWorkShiftComparison,
      CalendarRangeState,
      FriendWorkShiftComparisonKey
    >((ref, key) {
      final comparison = FriendWorkShiftComparison(
        account_id: key.account_id,
        service: ref.watch(workShiftServiceProvider),
      );
      ref.listen(authProvider, (_, auth) {
        if (auth.status != AuthStatus.authenticated ||
            auth.requires_profile_setup ||
            auth.user?.id != key.account_id) {
          comparison.stop(discard: true);
        }
      });
      return comparison;
    });

class FriendWorkShiftComparison extends StateNotifier<CalendarRangeState> {
  FriendWorkShiftComparison({
    required String account_id,
    required WorkShiftService service,
  }) : _account_id = account_id,
       _service = service,
       super(const CalendarRangeState());

  final String _account_id;
  final WorkShiftService _service;
  final _requests =
      <String, ({AccountRequestScope scope, Set<String> months})>{};

  void show(FriendWorkShiftViewport viewport) {
    final needed = {
      calendarMonthKey(viewport.first_month),
      calendarMonthKey(viewport.last_month),
      calendarMonthKey(viewport.focused_month),
    };
    final available = {...state.loaded_months, ...state.loading_months};
    if (!available.containsAll(needed)) {
      unawaited(_load(viewport.focused_month));
    }
    final selected = viewport.selected_month;
    if (selected != null) {
      final month = calendarMonthKey(selected);
      if (!state.loaded_months.contains(month) &&
          !state.loading_months.contains(month)) {
        unawaited(_load(selected));
      }
    }
  }

  Future<void> _load(DateTime month) async {
    final range = calendarThreeMonthRange(month);
    final months = {
      calendarMonthKey(range.start_date),
      calendarMonthKey(month),
      calendarMonthKey(range.end_date),
    };
    final key = calendarMonthKey(month);
    if (_requests.containsKey(key)) return;
    final scope = AccountRequestScope(_account_id);
    _requests[key] = (scope: scope, months: months);
    state = state.copyWith(
      loading_months: {...state.loading_months, ...months},
    );

    Object? failure;
    try {
      final response = await _service.getWorkShifts(
        startDate: range.start_date,
        endDate: range.end_date,
        request_scope: scope,
      );
      if (!mounted || scope.cancel_token.isCancelled) return;
      if (!response.success) throw const FormatException('근무표 조회 실패');

      state = state.copyWith(
        work_shifts_by_date: {
          ...state.work_shifts_by_date,
          for (final shift in response.data.workShifts)
            if (months.contains(calendarMonthKey(shift.workDate)) &&
                !state.loaded_months.contains(calendarMonthKey(shift.workDate)))
              normalizeCalendarDate(shift.workDate): shift,
        },
        loaded_months: {...state.loaded_months, ...months},
      );
    } on Object catch (error) {
      failure = error;
    } finally {
      if (mounted && !scope.cancel_token.isCancelled) {
        _requests.remove(key);
        state = state.copyWith(
          last_error: failure,
          loading_months: {
            for (final pending in _requests.values) ...pending.months,
          },
        );
      }
    }
  }

  void stop({required bool discard}) {
    for (final request in _requests.values) {
      request.scope.cancel();
    }
    _requests.clear();
    if (discard) {
      state = const CalendarRangeState();
    } else if (state.is_loading || state.last_error != null) {
      state = state.copyWith(loading_months: {}, clear_error: true);
    }
  }

  @override
  void dispose() {
    for (final request in _requests.values) {
      request.scope.cancel();
    }
    super.dispose();
  }
}
