// ignore_for_file: non_constant_identifier_names

import 'package:flutter/cupertino.dart';

import '../../../../core/utils/color_parser.dart';
import '../../../shift_alarm/domain/shift_alarm_settings.dart';

/// API 응답의 근무 타입 정보 모델
class ShiftTypeApiModel {
  final String shiftTypeId;
  final String code;
  final String name;
  final int? color;
  final int? baseColor;
  final int colorIntensity;
  final int? sortOrder;
  final String? startTime; // "06:30:00" 형식
  final String? endTime; // "15:00:00" 형식
  final bool crossesMidnight;
  final int durationMinutes;
  final ShiftAlarmSettings? alarm_settings;

  ShiftTypeApiModel({
    required this.shiftTypeId,
    required this.code,
    required this.name,
    this.color,
    int? baseColor,
    this.colorIntensity = 100,
    this.sortOrder,
    this.startTime,
    this.endTime,
    required this.crossesMidnight,
    required this.durationMinutes,
    this.alarm_settings,
  }) : baseColor = baseColor ?? color;

  factory ShiftTypeApiModel.fromJson(Map<String, dynamic> json) {
    final color = parseApiColorValue(json['color']);
    final base_color = parseApiColorValue(json['base_color']) ?? color;
    final raw_color_intensity = json['color_intensity'];
    final color_intensity =
        raw_color_intensity is int &&
            raw_color_intensity >= 0 &&
            raw_color_intensity <= 100
        ? raw_color_intensity
        : 100;

    return ShiftTypeApiModel(
      shiftTypeId: json['shift_type_id'] as String,
      code: json['code'] as String,
      name: json['name'] as String,
      color: color,
      baseColor: base_color,
      colorIntensity: color_intensity,
      sortOrder: json['sort_order'] as int?,
      startTime: json['start_time'] as String?,
      endTime: json['end_time'] as String?,
      crossesMidnight: json['crosses_midnight'] as bool,
      durationMinutes: json['duration_minutes'] as int,
      alarm_settings: ShiftAlarmSettings.readOptional(json),
    );
  }

  /// 시간을 "HH:mm" 형식으로 변환 (UI 표시용)
  String? get startTimeDisplay {
    if (startTime == null) return null;
    return startTime!.substring(0, 5); // "06:30:00" -> "06:30"
  }

  String? get endTimeDisplay {
    if (endTime == null) return null;
    return endTime!.substring(0, 5); // "15:00:00" -> "15:00"
  }

  /// Color 객체로 변환
  Color? get colorValue {
    if (color == null) return null;
    return Color(color!);
  }

  /// 농도 적용 전 기준 색상을 Color 객체로 변환
  Color? get baseColorValue {
    if (baseColor == null) return null;
    return Color(baseColor!);
  }
}

/// 근무 타입 목록 응답 데이터
class ShiftTypesData {
  final String templateId;
  final String templateName;
  final List<ShiftTypeApiModel> shiftTypes;

  ShiftTypesData({
    required this.templateId,
    required this.templateName,
    required this.shiftTypes,
  });

  factory ShiftTypesData.fromJson(Map<String, dynamic> json) {
    return ShiftTypesData(
      templateId: json['template_id'] as String,
      templateName: json['template_name'] as String,
      shiftTypes: (json['shift_types'] as List)
          .map((e) => ShiftTypeApiModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

/// 근무 타입 목록 응답
class ShiftTypesResponse {
  final bool success;
  final ShiftTypesData data;

  ShiftTypesResponse({required this.success, required this.data});

  factory ShiftTypesResponse.fromJson(Map<String, dynamic> json) {
    // API 응답이 { success, data } 형태인지, 직접 데이터인지 확인
    if (json.containsKey('success') && json.containsKey('data')) {
      // 표준 형태: { success: true, data: {...} }
      return ShiftTypesResponse(
        success: json['success'] as bool? ?? true,
        data: ShiftTypesData.fromJson(json['data'] as Map<String, dynamic>),
      );
    } else {
      // 직접 데이터 형태: { template_id, template_name, shift_types }
      return ShiftTypesResponse(
        success: true,
        data: ShiftTypesData.fromJson(json),
      );
    }
  }
}

/// 근무 타입 추가 요청
class CreateShiftTypeRequest {
  final String code;
  final String name;
  final int? color;
  final int? baseColor;
  final int? colorIntensity;
  final String? startTime; // "HH:mm:ss" 형식
  final String? endTime; // "HH:mm:ss" 형식
  final int? sortOrder;
  final Map<String, Object> alarm_changes;

  CreateShiftTypeRequest({
    required this.code,
    required this.name,
    this.color,
    this.baseColor,
    this.colorIntensity,
    this.startTime,
    this.endTime,
    this.sortOrder,
    this.alarm_changes = const {},
  });

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{'code': code, 'name': name};
    _writeColorFields(
      json,
      color: color,
      base_color: baseColor,
      color_intensity: colorIntensity,
    );
    if (startTime != null) json['start_time'] = startTime;
    if (endTime != null) json['end_time'] = endTime;
    if (sortOrder != null) json['sort_order'] = sortOrder;
    return json..addAll(alarm_changes);
  }
}

/// 근무 타입 추가 응답
class CreateShiftTypeResponse {
  final bool success;
  final ShiftTypeApiModel data;

  CreateShiftTypeResponse({required this.success, required this.data});

  factory CreateShiftTypeResponse.fromJson(Map<String, dynamic> json) {
    return CreateShiftTypeResponse(
      success: json['success'] as bool? ?? true,
      data: ShiftTypeApiModel.fromJson(json['data'] as Map<String, dynamic>),
    );
  }
}

/// 근무 타입 수정 요청
class UpdateShiftTypeRequest {
  final String? code;
  final String? name;
  final int? color;
  final int? baseColor;
  final int? colorIntensity;
  final String? startTime; // "HH:mm:ss" 형식 또는 null
  final String? endTime; // "HH:mm:ss" 형식 또는 null
  final int? sortOrder;
  final Map<String, Object> alarm_changes;
  final bool include_times;

  UpdateShiftTypeRequest({
    this.code,
    this.name,
    this.color,
    this.baseColor,
    this.colorIntensity,
    this.startTime,
    this.endTime,
    this.sortOrder,
    this.alarm_changes = const {},
    this.include_times = true,
  });

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (code != null) json['code'] = code;
    if (name != null) json['name'] = name;
    _writeColorFields(
      json,
      color: color,
      base_color: baseColor,
      color_intensity: colorIntensity,
    );
    // 기존 호출은 시간 쌍을 포함하며, 명시적 null은 시간 해제다.
    if (include_times) {
      json['start_time'] = startTime;
      json['end_time'] = endTime;
    }
    if (sortOrder != null) json['sort_order'] = sortOrder;
    return json..addAll(alarm_changes);
  }
}

void _writeColorFields(
  Map<String, dynamic> json, {
  required int? color,
  required int? base_color,
  required int? color_intensity,
}) {
  final has_base_color = base_color != null;
  final has_color_intensity = color_intensity != null;

  if (has_base_color != has_color_intensity) {
    throw ArgumentError('baseColor와 colorIntensity는 함께 전달해야 합니다.');
  }

  if (color_intensity != null &&
      (color_intensity < 0 || color_intensity > 100)) {
    throw RangeError.range(color_intensity, 0, 100, 'colorIntensity');
  }

  if (has_base_color) {
    final alpha = (base_color >> 24) & 0xff;
    if (alpha != 0xff) {
      throw ArgumentError.value(
        base_color,
        'baseColor',
        '불투명 #FFRRGGBB 색상이어야 합니다.',
      );
    }

    json['base_color'] = formatApiColorValue(base_color);
    json['color_intensity'] = color_intensity!;
    return;
  }

  if (color != null) {
    json['color'] = formatApiColorValue(color);
  }
}

/// 근무 타입 수정 응답
class UpdateShiftTypeResponse {
  final bool success;
  final ShiftTypeApiModel data;

  UpdateShiftTypeResponse({required this.success, required this.data});

  factory UpdateShiftTypeResponse.fromJson(Map<String, dynamic> json) {
    return UpdateShiftTypeResponse(
      success: json['success'] as bool? ?? true,
      data: ShiftTypeApiModel.fromJson(json['data'] as Map<String, dynamic>),
    );
  }
}

/// 근무 타입 삭제 응답
class DeleteShiftTypeResponse {
  final bool success;
  final DeleteShiftTypeData data;

  DeleteShiftTypeResponse({required this.success, required this.data});

  factory DeleteShiftTypeResponse.fromJson(Map<String, dynamic> json) {
    return DeleteShiftTypeResponse(
      success: json['success'] as bool? ?? true,
      data: DeleteShiftTypeData.fromJson(json['data'] as Map<String, dynamic>),
    );
  }
}

class DeleteShiftTypeData {
  final String shiftTypeId;
  final DateTime deletedAt;

  DeleteShiftTypeData({required this.shiftTypeId, required this.deletedAt});

  factory DeleteShiftTypeData.fromJson(Map<String, dynamic> json) {
    return DeleteShiftTypeData(
      shiftTypeId: json['shift_type_id'] as String,
      deletedAt: DateTime.parse(json['deleted_at'] as String),
    );
  }
}
