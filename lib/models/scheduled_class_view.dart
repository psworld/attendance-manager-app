import 'package:attendance_manager_app/models/subject.dart';
import 'package:attendance_manager_app/models/teacher.dart';

// A "View Model" for the UI, combining data from timetable, exceptions, subjects, and teachers.
class ScheduledClassView {
  final DateTime date;
  final String startTime; // "HH:mm"
  final String endTime; // "HH:mm"

  // Details
  final Subject subject;
  final Teacher? teacher;
  final String? location;

  // Can be used to trace back to original entry if needed for editing/cancelling
  final int? timetableId;
  final int? exceptionId;

  ScheduledClassView({
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.subject,
    this.teacher,
    this.location,
    this.timetableId,
    this.exceptionId,
  });
}
