// ignore_for_file: non_constant_identifier_names

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/navigation/app_navigation.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/korean_holidays.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../calendar/application/calendar_range_state.dart';
import '../../../calendar/data/models/event_api_model.dart';
import '../../../calendar/data/models/work_shift_api_model.dart';
import '../../../calendar/presentation/controllers/calendar_viewport_controller.dart';
import '../../../calendar/presentation/models/calendar_day_presentation.dart';
import '../../../calendar/presentation/models/calendar_layout_policy.dart';
import '../../../calendar/presentation/widgets/calendar_month_view.dart';
import '../../../calendar/presentation/widgets/calendar_schedule_card.dart';
import '../../../calendar/presentation/widgets/calendar_viewport.dart';
import '../../../calendar/presentation/widgets/year_month_picker_sheet.dart';
import '../../data/models/friend_model.dart';
import '../providers/friend_calendar_range_provider.dart';
import '../providers/friend_calendar_shift_preference.dart';
import '../providers/friend_provider.dart';
import '../providers/friend_work_shift_comparison.dart';
import 'friend_detail_page.dart';

/// 친구 캘린더 조회 페이지
class FriendCalendarPage extends ConsumerStatefulWidget {
  final FriendModel friend;

  const FriendCalendarPage({super.key, required this.friend});

  @override
  ConsumerState<FriendCalendarPage> createState() => _FriendCalendarPageState();
}

class _FriendCalendarPageState extends ConsumerState<FriendCalendarPage> {
  static final _viewport_controller = const CalendarViewportController();
  final _calendar_state_key = GlobalKey();
  final _comparison_screen = Object();

  late FriendModel _friend;
  DateTime _focusedDay = DateTime.now();
  DateTime? _detail_day;
  int _overview_focus_revision = 0;
  int _detail_dismiss_revision = 0;
  String? _comparison_account_id;
  bool? _show_own_work_shifts;
  ({FriendWorkShiftComparisonKey key, FriendWorkShiftViewport? viewport})?
  _comparison_input;

  CalendarFormat get _visibleCalendarFormat =>
      CalendarLayoutPolicy.visibleFormat(
        screen_height: MediaQuery.sizeOf(context).height,
        preferred_format: CalendarFormat.month,
        is_month_overview: _detail_day == null,
      );

  double get _calendarRowHeight => CalendarLayoutPolicy.rowHeight(
    screen_height: MediaQuery.sizeOf(context).height,
    layout_mode: CalendarCellLayoutMode.detailed,
  );

  @override
  void initState() {
    super.initState();
    _friend = widget.friend;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadCalendarData(_focusedDay);
      _loadHolidays(_focusedDay);
    });
  }

  DateTime _normalizeDate(DateTime date) {
    return normalizeCalendarDate(date);
  }

  Future<void> _loadHolidays(DateTime focused_day) async {
    try {
      await KoreanHolidays.getHolidaysForYear(
        focused_day.year,
        month: focused_day.month,
      );
      if (mounted) setState(() {});
    } catch (error) {
      debugPrint('친구 캘린더 공휴일 로딩 실패: $error');
    }
  }

  bool _isHoliday(DateTime date) {
    return KoreanHolidays.isFixedHoliday(date);
  }

  Future<void> _loadCalendarData(DateTime focusedMonth) {
    return ref
        .read(friendCalendarRangeProvider(_friend.userId).notifier)
        .ensureMonthLoaded(focusedMonth);
  }

  String _getErrorMessage(dynamic error) {
    if (error is ApiException) {
      return error.message;
    }
    return '캘린더를 불러오지 못했습니다.';
  }

  WorkShiftApiModel? _getWorkShiftForDay(DateTime day) {
    return ref
        .read(friendCalendarRangeProvider(_friend.userId))
        .workShiftFor(day);
  }

  List<EventApiModel> _getEventsForDay(DateTime day) {
    return ref.read(friendCalendarRangeProvider(_friend.userId)).eventsFor(day);
  }

  bool _canGoToPreviousMonth() {
    return _viewport_controller.canMoveMonth(_focusedDay, -1);
  }

  bool _canGoToNextMonth() {
    return _viewport_controller.canMoveMonth(_focusedDay, 1);
  }

  void _goToPreviousMonth() {
    final previous_month = _viewport_controller.monthAt(_focusedDay, -1);
    if (previous_month == null) return;
    _moveToMonth(previous_month);
  }

  void _goToNextMonth() {
    final next_month = _viewport_controller.monthAt(_focusedDay, 1);
    if (next_month == null) return;
    _moveToMonth(next_month);
  }

  void _toggleTodayDetail() {
    final today = _normalizeDate(DateTime.now());
    final today_is_visible = CalendarLayoutPolicy.pageContainsDate(
      focused_day: _focusedDay,
      format: _visibleCalendarFormat,
      date: today,
    );
    if (today_is_visible && isSameDay(_detail_day, today)) {
      setState(() => _detail_dismiss_revision++);
      return;
    }
    setState(() {
      _detail_day = today;
      if (!today_is_visible) {
        _focusedDay = today;
        _overview_focus_revision++;
      }
    });
    _loadCalendarData(today);
    _loadHolidays(today);
  }

  void _moveToMonth(DateTime focusedMonth) {
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _focusedDay = focusedMonth;
      });
      _loadCalendarData(focusedMonth);
      _loadHolidays(focusedMonth);
    });
  }

  Future<void> _showYearMonthPicker() async {
    final selected_date = await showYearMonthPickerSheet(
      context: context,
      initial_date: _focusedDay,
      first_year: 2000,
      last_year: 2050,
    );

    if (selected_date == null || !mounted) return;
    _moveToMonth(selected_date);
  }

  Future<void> _navigateToSettings() async {
    final result = await Navigator.of(context).push<FriendDetailResult>(
      CupertinoPageRoute<FriendDetailResult>(
        builder: (context) => FriendDetailPage(friend: _friend),
      ),
    );
    if (!mounted || result == null) return;

    if (result == FriendDetailResult.deleted) {
      final navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.pop();
      }
      return;
    }

    await _refreshFriend();
  }

  Future<void> _refreshFriend() async {
    await ref.read(friendListProvider.notifier).loadFriends();
    if (!mounted) return;

    final friends = ref.read(friendListProvider).friends;
    for (final friend in friends) {
      if (friend.userId == _friend.userId) {
        setState(() => _friend = friend);
        return;
      }
    }
  }

  void _showErrorDialog(String message) {
    showCupertinoDialog<void>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('오류'),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('확인'),
          ),
        ],
      ),
    );
  }

  FriendWorkShiftViewport _comparisonViewport() {
    final format = _visibleCalendarFormat;
    final first_day = CalendarLayoutPolicy.pageStart(_focusedDay, format);
    final last_day = first_day.add(
      Duration(
        days: CalendarLayoutPolicy.weekCount(format, _focusedDay) * 7 - 1,
      ),
    );
    final selected = _detail_day;
    return (
      focused_month: DateTime(_focusedDay.year, _focusedDay.month),
      first_month: DateTime(first_day.year, first_day.month),
      last_month: DateTime(last_day.year, last_day.month),
      selected_month: selected == null
          ? null
          : DateTime(selected.year, selected.month),
    );
  }

  CalendarRangeState _watchComparison({
    required String account_id,
    required FriendWorkShiftViewport? viewport,
  }) {
    final key = (account_id: account_id, screen: _comparison_screen);
    final provider = friendWorkShiftComparisonProvider(key);
    final state = ref.watch(provider);
    final input = (key: key, viewport: viewport);
    if (_comparison_input != input) {
      _comparison_input = input;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _comparison_input != input) return;
        final notifier = ref.read(provider.notifier);
        if (viewport == null) {
          notifier.stop(discard: false);
        } else {
          notifier.show(viewport);
        }
      });
    }
    return state;
  }

  @override
  Widget build(BuildContext context) {
    final calendar_range_state = ref.watch(
      friendCalendarRangeProvider(_friend.userId),
    );
    ref.listen<CalendarRangeState>(
      friendCalendarRangeProvider(_friend.userId),
      (previous, next) {
        if (next.is_access_denied && previous?.is_access_denied != true) {
          final input = _comparison_input;
          _comparison_input = null;
          if (input != null) {
            ref
                .read(friendWorkShiftComparisonProvider(input.key).notifier)
                .stop(discard: true);
          }
        }
        if (next.last_error == null ||
            previous?.error_revision == next.error_revision) {
          return;
        }
        final error = next.last_error;
        if (error is ApiException &&
            error.statusCode == 403 &&
            error.code == 'CALENDAR_ACCESS_DENIED') {
          return;
        }
        _showErrorDialog(_getErrorMessage(next.last_error));
      },
    );

    final account_id = ref.watch(
      authProvider.select(
        (state) =>
            state.status == AuthStatus.authenticated &&
                !state.requires_profile_setup
            ? state.user?.id
            : null,
      ),
    );
    if (_comparison_account_id != account_id) {
      _comparison_account_id = account_id;
      _show_own_work_shifts = null;
      _comparison_input = null;
    }
    final preference = account_id == null
        ? null
        : ref.watch(friendCalendarShiftPreferenceProvider(account_id));
    if (preference != null && !preference.is_loading && !preference.is_saving) {
      _show_own_work_shifts ??= preference.enabled;
    }
    final can_compare =
        _show_own_work_shifts != null &&
        !calendar_range_state.is_access_denied &&
        calendar_range_state.loaded_months.isNotEmpty;
    final is_comparing = can_compare && _show_own_work_shifts == true;
    final viewport = is_comparing ? _comparisonViewport() : null;
    final own_range = account_id == null
        ? null
        : _watchComparison(account_id: account_id, viewport: viewport);
    final visible_own_range = is_comparing ? own_range : null;

    return CupertinoPageScaffold(
      backgroundColor: AppTheme.of(context).background_color,
      navigationBar: CupertinoNavigationBar(
        // 달력 아래 일정 목록의 스크롤과 헤더 배경을 분리한다.
        automaticBackgroundVisibility: false,
        backgroundColor: AppTheme.of(context).background_color,
        border: null,
        middle: Text(
          _friend.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (account_id != null)
              _buildComparisonButton(
                can_compare: can_compare,
                is_comparing: is_comparing,
              ),
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: _navigateToSettings,
              child: const Icon(CupertinoIcons.gear, semanticLabel: '친구 설정'),
            ),
          ],
        ),
      ),
      child: AppTabBody(
        child: SafeArea(
          bottom: false,
          child: CalendarPageBody(
            key_prefix: 'friend-calendar',
            calendar: _buildCalendarSection(
              calendar_range_state,
              own_range: visible_own_range,
              viewport: viewport,
            ),
            schedule: _detail_day == null
                ? null
                : _buildSelectedDaySchedule(
                    is_content_hidden: calendar_range_state.is_access_denied,
                    own_range: visible_own_range,
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildComparisonButton({
    required bool can_compare,
    required bool is_comparing,
  }) {
    final theme = AppTheme.of(context);
    final android = defaultTargetPlatform == TargetPlatform.android;
    return Semantics(
      label: '내 근무 같이 보기',
      toggled: is_comparing,
      child: CupertinoButton(
        key: const ValueKey('friend-calendar-own-shifts-toggle'),
        minimumSize: Size(android ? 48 : 44, 44),
        padding: EdgeInsets.zero,
        onPressed: can_compare
            ? () => setState(() => _show_own_work_shifts = !is_comparing)
            : null,
        child: Icon(
          is_comparing
              ? CupertinoIcons.square_fill_on_square_fill
              : CupertinoIcons.square_on_square,
          size: 20,
          color: can_compare ? theme.primary_color : theme.outline_color,
        ),
      ),
    );
  }

  Widget _buildCalendarSection(
    CalendarRangeState calendar_range_state, {
    required CalendarRangeState? own_range,
    required FriendWorkShiftViewport? viewport,
  }) {
    final comparison_failed =
        own_range != null &&
        own_range.last_error != null &&
        !own_range.is_loading &&
        viewport != null &&
        [viewport.first_month, viewport.focused_month, viewport.last_month].any(
          (day) => !own_range.loaded_months.contains(calendarMonthKey(day)),
        );
    return CalendarViewport(
      focused_day: _focusedDay,
      is_month_overview: _detail_day == null,
      can_go_to_previous_month: _canGoToPreviousMonth(),
      can_go_to_next_month: _canGoToNextMonth(),
      onPreviousMonth: _goToPreviousMonth,
      onNextMonth: _goToNextMonth,
      onSelectYearMonth: _showYearMonthPicker,
      onToday: _toggleTodayDetail,
      today_key: const ValueKey('friend-calendar-today-button'),
      trailing: calendar_range_state.is_loading || own_range?.is_loading == true
          ? const CupertinoActivityIndicator(radius: 8)
          : const SizedBox.shrink(),
      header_details: comparison_failed
          ? Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  '비교할 근무를 불러오지 못했어요',
                  style: AppTheme.of(context).body_small,
                ),
              ),
            )
          : null,
      month_view: CalendarMonthView<dynamic>(
        focus_revision: _overview_focus_revision,
        calendar_key: const ValueKey('friend-calendar'),
        calendar_state_key: _calendar_state_key,
        focused_day: _focusedDay,
        selected_day: _detail_day,
        calendar_format: _visibleCalendarFormat,
        row_height: _calendarRowHeight,
        cell_layout: own_range == null
            ? CalendarCellLayout.badge
            : CalendarCellLayout.comparison,
        is_month_overview: _detail_day == null,
        day_presentation_builder: (date) {
          final friend_badge = _workShiftBadge(_getWorkShiftForDay(date));
          final own_badge = _workShiftBadge(own_range?.workShiftFor(date));
          final events = _getEventsForDay(date);
          return CalendarDayPresentation(
            date_role: _getCalendarDateRole(date),
            events: [
              for (final event in events)
                CalendarEventPresentation(
                  id: event.eventId,
                  title: event.title,
                  start_at: event.startAt,
                  end_at: event.endAt,
                  color: AppTheme.of(context).primary_color,
                ),
            ],
            indicator:
                own_range != null && (friend_badge != null || own_badge != null)
                ? CalendarComparisonIndicator(
                    friend: friend_badge,
                    own: own_badge,
                  )
                : friend_badge,
          );
        },
        holiday_predicate: _isHoliday,
        onDaySelected: (selected_day, focused_day) {
          setState(() {
            _detail_day = _normalizeDate(selected_day);
            _focusedDay = _detail_day!;
          });
          _loadCalendarData(selected_day);
          _loadHolidays(selected_day);
        },
        onPageChanged: (focused_day) {
          SchedulerBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            setState(() {
              _focusedDay = focused_day;
            });
            _loadCalendarData(focused_day);
            _loadHolidays(focused_day);
          });
        },
      ),
    );
  }

  CalendarBadgeIndicator? _workShiftBadge(WorkShiftApiModel? shift) =>
      shift == null
      ? null
      : CalendarBadgeIndicator(
          text: shift.shiftTypeCode,
          color: Color(shift.shiftTypeColor ?? 0xFF8E8E93),
        );

  CalendarDateRole _getCalendarDateRole(DateTime date) {
    if (_isHoliday(date) || date.weekday == DateTime.sunday) {
      return CalendarDateRole.holiday;
    }
    if (date.weekday == DateTime.saturday) {
      return CalendarDateRole.saturday;
    }
    return CalendarDateRole.weekday;
  }

  Widget _buildSelectedDaySchedule({
    required bool is_content_hidden,
    required CalendarRangeState? own_range,
  }) {
    final selectedDate = _detail_day!;
    final range = ref.read(friendCalendarRangeProvider(_friend.userId));
    final is_loaded = range.loaded_months.contains(
      calendarMonthKey(selectedDate),
    );
    final workShift = _getWorkShiftForDay(selectedDate);
    final events = _getEventsForDay(selectedDate);
    final holiday_name = _isHoliday(selectedDate)
        ? KoreanHolidays.getHolidayName(selectedDate) ?? '공휴일'
        : null;

    return CalendarScheduleCard(
      key: const ValueKey('friend-selected-day-schedule-card'),
      onClose: () => setState(() => _detail_day = null),
      dismiss_revision: _detail_dismiss_revision,
      is_loading: !is_loaded && range.last_error == null,
      load_error: !is_loaded && range.last_error != null
          ? '일정을 불러오지 못했습니다.'
          : null,
      onRetry: () => _loadCalendarData(selectedDate),
      selected_date: selectedDate,
      work_shift: workShift,
      work_shift_item_builder: own_range == null
          ? null
          : (shift, _) =>
                CalendarWorkShiftItem(work_shift: shift, owner_label: '친구 근무'),
      additional_work_shift: own_range == null
          ? null
          : _buildOwnWorkShift(own_range, selectedDate),
      schedule_count_label: own_range == null ? '일정' : '친구 일정',
      events: events,
      holiday_name: holiday_name,
      is_content_hidden: is_content_hidden,
    );
  }

  Widget _buildOwnWorkShift(CalendarRangeState range, DateTime selected_date) {
    final shift = range.workShiftFor(selected_date);
    if (shift != null) {
      return CalendarWorkShiftItem(
        key: const ValueKey('friend-calendar-own-shift-detail'),
        work_shift: shift,
        owner_label: '내 근무',
      );
    }
    final month = calendarMonthKey(selected_date);
    final String status;
    if (range.loaded_months.contains(month)) {
      status = '등록된 근무 없음';
    } else if (range.loading_months.contains(month) ||
        range.last_error == null) {
      status = '불러오는 중';
    } else {
      status = '불러오지 못했어요';
    }
    return Padding(
      key: const ValueKey('friend-calendar-own-shift-detail'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text('내 근무 · $status', style: AppTheme.of(context).body_small),
      ),
    );
  }
}
