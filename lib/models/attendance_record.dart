import 'package:json_annotation/json_annotation.dart';

part 'attendance_record.g.dart';

enum AttendanceStatus { attended, missed }

@JsonSerializable()
class AttendanceRecord {
  int? id;
  final int subjectId;
  final DateTime timestamp;
  final AttendanceStatus status;

  AttendanceRecord({
    this.id,
    required this.subjectId,
    required this.timestamp,
    required this.status,
  });

  factory AttendanceRecord.fromMap(Map<String, dynamic> map) {
    return AttendanceRecord(
      id: map['id'],
      subjectId: map['subjectId'],
      timestamp: DateTime.parse(map['timestamp'] as String),
      status: AttendanceStatus.values.byName(map['status'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'subjectId': subjectId,
      'timestamp': timestamp.toIso8601String(),
      'status': status.name,
    };
  }

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) =>
      _$AttendanceRecordFromJson(json);

  Map<String, dynamic> toJson() => _$AttendanceRecordToJson(this);
}
