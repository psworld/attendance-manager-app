// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'attendance_record.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AttendanceRecord _$AttendanceRecordFromJson(Map<String, dynamic> json) =>
    AttendanceRecord(
      id: (json['id'] as num?)?.toInt(),
      subjectId: (json['subjectId'] as num).toInt(),
      timestamp: DateTime.parse(json['timestamp'] as String),
      status: $enumDecode(_$AttendanceStatusEnumMap, json['status']),
      remark: json['remark'] as String?,
      teacherId: (json['teacherId'] as num?)?.toInt(),
      modality: json['modality'] as String?,
      classCount: (json['classCount'] as num?)?.toInt() ?? 1,
      objective: json['objective'] as String?,
      startTime: json['startTime'] as String?,
      endTime: json['endTime'] as String?,
      timetableEntryId: (json['timetableEntryId'] as num?)?.toInt(),
      scheduleExceptionId: (json['scheduleExceptionId'] as num?)?.toInt(),
    );

Map<String, dynamic> _$AttendanceRecordToJson(AttendanceRecord instance) =>
    <String, dynamic>{
      'id': instance.id,
      'subjectId': instance.subjectId,
      'timestamp': instance.timestamp.toIso8601String(),
      'status': _$AttendanceStatusEnumMap[instance.status]!,
      'remark': instance.remark,
      'teacherId': instance.teacherId,
      'modality': instance.modality,
      'classCount': instance.classCount,
      'objective': instance.objective,
      'startTime': instance.startTime,
      'endTime': instance.endTime,
      'timetableEntryId': instance.timetableEntryId,
      'scheduleExceptionId': instance.scheduleExceptionId,
    };

const _$AttendanceStatusEnumMap = {
  AttendanceStatus.attended: 'attended',
  AttendanceStatus.missed: 'missed',
};
