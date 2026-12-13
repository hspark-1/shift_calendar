// ignore_for_file: non_constant_identifier_names

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/account_request_scope.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_error_handler.dart';
import '../models/work_shift_api_model.dart';
import '../../../shift_alarm/domain/shift_alarm_schedule.dart';
import '../../../home_widget/application/widget_sync_coordinator.dart';
import '../../../shift_alarm/application/shift_alarm_coordinator.dart';

/// WorkShiftService Provider
final workShiftServiceProvider = Provider<WorkShiftService>((ref) {
  final dio = ref.watch(dioProvider);
  return WorkShiftService(
    dio,
    on_changed: () {
      unawaited(ref.read(widgetSyncCoordinatorProvider).sync(force: true));
      ref.read(shiftAlarmProvider.notifier).onDataChanged();
    },
  );
});

/// 근무표 조회/생성/수정/삭제 서비스
class WorkShiftService {
  final Dio _dio;
  final void Function()? on_changed;

  WorkShiftService(this._dio, {this.on_changed});

  /// 날짜 형식 변환 (YYYY-MM-DD)
  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  /// 기간별 근무표 조회
  ///
  /// 엔드포인트: GET /api/v1/work-shifts?start_date=YYYY-MM-DD&end_date=YYYY-MM-DD
  /// 인증: 필요
  Future<WorkShiftsResponse> getWorkShifts({
    required DateTime startDate,
    required DateTime endDate,
    AccountRequestScope? request_scope,
  }) async {
    try {
      final response = await _dio.get(
        ApiConstants.work_shifts,
        queryParameters: {
          'start_date': _formatDate(startDate),
          'end_date': _formatDate(endDate),
        },
        options: request_scope?.options,
        cancelToken: request_scope?.cancel_token,
      );
      return WorkShiftsResponse.fromJson(response.data);
    } on DioException catch (e) {
      throw handleApiError(e);
    }
  }

  Future<List<ShiftAlarmWork>> getWorkShiftsForAlarms({
    required DateTime start_date,
    required DateTime end_date,
    CancelToken? cancel_token,
  }) async {
    try {
      final response = await _dio.get<Object?>(
        ApiConstants.work_shifts,
        queryParameters: {
          'start_date': _formatDate(start_date),
          'end_date': _formatDate(end_date),
          'include_alarm_settings': true,
        },
        options: Options(headers: {'Cache-Control': 'no-cache'}),
        cancelToken: cancel_token,
      );
      if (response.data case {
        'success': true,
        'data': {
          'alarm_settings_version': final int version,
          'work_shifts': final List rows,
        },
      } when version == 1) {
        final rows_by_id = <String>{};
        final dates = <DateTime>{};
        return [
          for (final row in rows)
            _parseAlarmRow(row, start_date, end_date, rows_by_id, dates),
        ];
      }
      throw const FormatException('서버의 출근 알람 계약을 확인할 수 없습니다.');
    } on DioException catch (error) {
      throw handleApiError(error);
    }
  }

  ShiftAlarmWork _parseAlarmRow(
    Object? row,
    DateTime start_date,
    DateTime end_date,
    Set<String> rows_by_id,
    Set<DateTime> dates,
  ) {
    if (row is! Map<String, dynamic>) {
      throw const FormatException('출근 알람 근무표 형식 오류');
    }
    final work = ShiftAlarmWork.fromJson(row);
    if (work.date.isBefore(start_date) ||
        work.date.isAfter(end_date) ||
        !rows_by_id.add(work.id) ||
        !dates.add(work.date)) {
      throw const FormatException('출근 알람 근무표 범위 또는 중복 오류');
    }
    return work;
  }

  /// 근무표 생성/수정 (UPSERT)
  ///
  /// 엔드포인트: POST /api/v1/work-shifts
  /// 인증: 필요
  Future<WorkShiftApiModel> upsertWorkShift({
    required DateTime workDate,
    required String shiftTypeCode,
    String? note,
  }) async {
    try {
      final response = await _dio.post(
        ApiConstants.work_shifts,
        data: {
          'work_date': _formatDate(workDate),
          'shift_type_code': shiftTypeCode,
          if (note != null) 'note': note,
        },
      );
      final result = WorkShiftApiModel.fromJson(
        response.data['data'] as Map<String, dynamic>,
      );
      on_changed?.call();
      return result;
    } on DioException catch (e) {
      throw handleApiError(e);
    }
  }

  /// 근무표 수정
  ///
  /// 엔드포인트: PUT /api/v1/work-shifts/:work_shift_id
  /// 인증: 필요
  Future<WorkShiftApiModel> updateWorkShift({
    required String workShiftId,
    String? shiftTypeCode,
    String? note,
  }) async {
    try {
      final response = await _dio.put(
        '${ApiConstants.work_shifts}/$workShiftId',
        data: {
          if (shiftTypeCode != null) 'shift_type_code': shiftTypeCode,
          if (note != null) 'note': note,
        },
      );
      final result = WorkShiftApiModel.fromJson(
        response.data['data'] as Map<String, dynamic>,
      );
      on_changed?.call();
      return result;
    } on DioException catch (e) {
      throw handleApiError(e);
    }
  }

  /// 근무표 삭제
  ///
  /// 엔드포인트: DELETE /api/v1/work-shifts/:work_shift_id
  /// 인증: 필요
  Future<void> deleteWorkShift(String workShiftId) async {
    try {
      await _dio.delete('${ApiConstants.work_shifts}/$workShiftId');
      on_changed?.call();
    } on DioException catch (e) {
      throw handleApiError(e);
    }
  }

  /// 근무표 배치 생성/수정 (UPSERT)
  ///
  /// 엔드포인트: POST /api/v1/work-shifts/batch
  /// 인증: 필요
  ///
  /// 요청 형식:
  /// {
  ///   "work_shifts": [
  ///     {
  ///       "work_date": "2024-01-15",
  ///       "shift_type_code": "D",
  ///       "note": "선택사항"
  ///     },
  ///     ...
  ///   ]
  /// }
  Future<WorkShiftsResponse> batchUpsertWorkShifts({
    required List<Map<String, dynamic>> workShifts,
  }) async {
    try {
      // 최대 100개 제한 검증
      if (workShifts.length > 100) {
        throw Exception('최대 100개의 근무 일정만 한 번에 저장할 수 있습니다.');
      }

      final response = await _dio.post(
        '${ApiConstants.work_shifts}/batch',
        data: {'work_shifts': workShifts},
      );
      final result = WorkShiftsResponse.fromJson(response.data);
      on_changed?.call();
      return result;
    } on DioException catch (e) {
      throw handleApiError(e);
    }
  }
}
