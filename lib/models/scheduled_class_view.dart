import 'package:attendance_manager_app/models/subject.dart';
import 'package:attendance_manager_app/models/teacher.dart';
import 'package:attendance_manager_app/models/timetable_entry.dart';

// A "View Model" for the UI, combining data from timetable, exceptions, subjects, and teachers.
class ScheduledClassView {
  final DateTime date;
  final String startTime; // "HH:mm"
  final String endTime; // "HH:mm"

  // Details
  final Subject subject;
  final Teacher? teacher;
  final String? modality;

  // Can be used to trace back to original entry if needed for editing/cancelling
  final int? timetableId;
  final int? exceptionId;

  // Raw entry for editing
  final TimetableEntry? timetableEntry;

  // Added class count to view model to support weighted attendance
  final int classCount;

  // Linked group ID
  final String? groupId;

  ScheduledClassView({
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.subject,
    this.teacher,
    this.modality,
    this.timetableId,
    this.exceptionId,
    this.timetableEntry,
    this.classCount = 1,
    this.groupId,
  });
}
