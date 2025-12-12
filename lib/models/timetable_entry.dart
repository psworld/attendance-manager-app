class TimetableEntry {
  int? id;
  final int subjectId;
  final int dayOfWeek; // 1 = Monday, 7 = Sunday
  final String startTime; // "HH:mm"
  final String endTime; // "HH:mm"
  final int? teacherId;
  final String? modality;
  final int scheduleId;
  final int classCount;
  final String? groupId;

  TimetableEntry({
    this.id,
    required this.subjectId,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    required this.scheduleId,
    this.teacherId,
    this.modality,
    this.classCount = 1,
    this.groupId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'subjectId': subjectId,
      'dayOfWeek': dayOfWeek,
      'startTime': startTime,
      'endTime': endTime,
      'teacherId': teacherId,
      'modality': modality,
      'scheduleId': scheduleId,
      'classCount': classCount,
      'groupId': groupId,
    };
  }

  factory TimetableEntry.fromMap(Map<String, dynamic> map) {
    return TimetableEntry(
      id: map['id'],
      subjectId: map['subjectId'],
      dayOfWeek: map['dayOfWeek'],
      startTime: map['startTime'],
      endTime: map['endTime'],
      teacherId: map['teacherId'],
      modality: map['modality'],
      scheduleId: map['scheduleId'] ?? 1, // Default to 1 for old data
      classCount: map['classCount'] ?? 1,
      groupId: map['groupId'],
    );
  }
}
