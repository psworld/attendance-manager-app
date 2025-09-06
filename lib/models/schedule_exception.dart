enum ExceptionStatus { added, cancelled }

class ScheduleException {
  int? id;
  final DateTime date;
  final ExceptionStatus status;
  final int? timetableId; // Which recurring class is cancelled

  // Fields for 'added' status
  final int? subjectId;
  final String? startTime; // "HH:mm"
  final String? endTime; // "HH:mm"
  final int? teacherId;
  final String? modality;
  final int scheduleId;

  ScheduleException({
    this.id,
    required this.date,
    required this.status,
    required this.scheduleId,
    this.timetableId,
    this.subjectId,
    this.startTime,
    this.endTime,
    this.teacherId,
    this.modality,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': date.toIso8601String().substring(0, 10), // Store as YYYY-MM-DD
      'status': status.name,
      'timetableId': timetableId,
      'subjectId': subjectId,
      'startTime': startTime,
      'endTime': endTime,
      'teacherId': teacherId,
      'modality': modality,
      'scheduleId': scheduleId,
    };
  }

  factory ScheduleException.fromMap(Map<String, dynamic> map) {
    return ScheduleException(
      id: map['id'],
      date: DateTime.parse(map['date']),
      status: ExceptionStatus.values.byName(map['status']),
      timetableId: map['timetableId'],
      subjectId: map['subjectId'],
      startTime: map['startTime'],
      endTime: map['endTime'],
      teacherId: map['teacherId'],
      modality: map['modality'],
      scheduleId: map['scheduleId'] ?? 1, // Default to 1 for old data
    );
  }
}
