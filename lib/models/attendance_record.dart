import 'package:json_annotation/json_annotation.dart';

part 'attendance_record.g.dart';

enum AttendanceStatus { attended, missed }

@JsonSerializable()
class AttendanceRecord {
  int? id;
  int subjectId;
  final DateTime timestamp;
  final AttendanceStatus status;
  String? remark;
  int? teacherId;
  String? modality;
  final int classCount;

  AttendanceRecord({
    this.id,
    required this.subjectId,
    required this.timestamp,
    required this.status,
    this.remark,
    this.teacherId,
    this.modality,
    this.classCount = 1,
  });

  factory AttendanceRecord.fromMap(Map<String, dynamic> map) {
    return AttendanceRecord(
      id: map['id'],
      subjectId: map['subjectId'],
      timestamp: DateTime.parse(map['timestamp'] as String),
      status: AttendanceStatus.values.byName(map['status'] as String),
      remark: map['remark'],
      teacherId: map['teacherId'],
      modality: map['modality'],
      classCount: map['classCount'] ?? 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'subjectId': subjectId,
      'timestamp': timestamp.toIso8601String(),
      'status': status.name,
      'remark': remark,
      'teacherId': teacherId,
      'modality': modality,
      'classCount': classCount,
    };
  }

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) =>
      _$AttendanceRecordFromJson(json);

  Map<String, dynamic> toJson() => _$AttendanceRecordToJson(this);
}
