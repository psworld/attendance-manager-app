import 'package:attendance_manager_app/models/schedule.dart';

/// A template for a timetable entry coming from a cloud source.
/// It uses names instead of IDs to be database-agnostic.
class TimetableEntryTemplate {
  final String subjectName;
  final String departmentName;
  final int dayOfWeek; // 1 = Monday, 7 = Sunday
  final String startTime; // "HH:mm"
  final String endTime; // "HH:mm"

  TimetableEntryTemplate({
    required this.subjectName,
    required this.departmentName,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
  });
}

/// A template for a full schedule from a cloud source.
class CloudScheduleTemplate {
  final Schedule schedule;
  final List<TimetableEntryTemplate> entries;

  CloudScheduleTemplate({required this.schedule, required this.entries});
}

/// A mock service to simulate fetching schedule templates from a cloud backend like Supabase.
class CloudScheduleService {
  // In a real app, this would be an API call.
  Future<List<CloudScheduleTemplate>> getCloudScheduleTemplates() async {
    // Simulate network delay
    await Future.delayed(const Duration(milliseconds: 800));
    return _sampleTemplates;
  }

  final List<CloudScheduleTemplate> _sampleTemplates = [
    CloudScheduleTemplate(
      schedule: Schedule(id: 101, name: 'Sample Engineering Semester'),
      entries: [
        TimetableEntryTemplate(departmentName: 'Computer Science', subjectName: 'Data Structures', dayOfWeek: 1, startTime: '09:00', endTime: '10:00'),
        TimetableEntryTemplate(departmentName: 'Computer Science', subjectName: 'Algorithms', dayOfWeek: 1, startTime: '10:00', endTime: '11:00'),
        TimetableEntryTemplate(departmentName: 'Electronics', subjectName: 'Digital Circuits', dayOfWeek: 2, startTime: '11:00', endTime: '12:00'),
        TimetableEntryTemplate(departmentName: 'Computer Science', subjectName: 'Data Structures', dayOfWeek: 3, startTime: '09:00', endTime: '10:00'),
        TimetableEntryTemplate(departmentName: 'Computer Science', subjectName: 'Database Systems', dayOfWeek: 4, startTime: '14:00', endTime: '15:00'),
        TimetableEntryTemplate(departmentName: 'Electronics', subjectName: 'Signal Processing', dayOfWeek: 5, startTime: '10:00', endTime: '11:00'),
      ],
    ),
    CloudScheduleTemplate(
      schedule: Schedule(id: 102, name: 'Sample Arts Semester'),
      entries: [
        TimetableEntryTemplate(departmentName: 'History', subjectName: 'World History 101', dayOfWeek: 1, startTime: '09:00', endTime: '10:30'),
        TimetableEntryTemplate(departmentName: 'Literature', subjectName: 'Classic English Novels', dayOfWeek: 2, startTime: '13:00', endTime: '14:30'),
        TimetableEntryTemplate(departmentName: 'History', subjectName: 'World History 101', dayOfWeek: 3, startTime: '09:00', endTime: '10:30'),
        TimetableEntryTemplate(departmentName: 'Philosophy', subjectName: 'Introduction to Logic', dayOfWeek: 4, startTime: '11:00', endTime: '12:30'),
        TimetableEntryTemplate(departmentName: 'Literature', subjectName: 'Classic English Novels', dayOfWeek: 5, startTime: '13:00', endTime: '14:30'),
      ],
    ),
  ];
}
