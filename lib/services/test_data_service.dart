import 'dart:math';

import 'package:attendance_manager_app/db/database_helper.dart';
import 'package:attendance_manager_app/models/attendance_record.dart';
import 'package:attendance_manager_app/models/department.dart';
import 'package:attendance_manager_app/models/schedule_exception.dart';
import 'package:attendance_manager_app/models/subject.dart';
import 'package:attendance_manager_app/models/teacher.dart';
import 'package:attendance_manager_app/models/timetable_entry.dart';
import 'package:attendance_manager_app/providers/planner_provider.dart';
import 'package:attendance_manager_app/providers/subject_provider.dart';
import 'package:attendance_manager_app/providers/teacher_provider.dart';

class TestDataService {
  final SubjectProvider subjectProvider;
  final TeacherProvider teacherProvider;
  final PlannerProvider plannerProvider;

  TestDataService(this.subjectProvider, this.teacherProvider, this.plannerProvider);

  Future<void> generateAndInsertData() async {
    final db = DatabaseHelper.instance;
    await db.clearAllData();

    final random = Random();

    // 1. Generate Departments (MBBS Themed)
    final departments = {
      'Anatomy': ['Dr. Gray', 'Dr. Netter'],
      'Physiology': ['Dr. Guyton', 'Dr. Hall'],
      'Biochemistry': ['Dr. Harper', 'Dr. Lehninger'],
      'Medicine': ['Dr. Harrison', 'Dr. Davidson'],
      'Surgery': ['Dr. Bailey', 'Dr. Love'],
      'Pediatrics': ['Dr. Nelson', 'Dr. Ghai'],
      'Obstetrics & Gynaecology': ['Dr. Williams', 'Dr. Shaw'],
    };
    
    final departmentIdMap = <String, int>{};
    final teacherIds = <int>[];
    for (final deptName in departments.keys) {
      final deptId = await db.insertDepartment(Department(name: deptName));
      departmentIdMap[deptName] = deptId;
      for (final teacherName in departments[deptName]!) {
        final teacherId = await db.insertTeacher(Teacher(name: teacherName, departmentId: deptId));
        teacherIds.add(teacherId);
      }
    }

    // 2. Generate Subjects and Records (MBBS Themed)
    final subjectsData = {
      'Anatomy': ['Anatomy Theory', 'Anatomy Dissection Hall'],
      'Physiology': ['Physiology Theory', 'Physiology Practicals'],
      'Biochemistry': ['Biochemistry Theory', 'Biochemistry Labs'],
      'Medicine': ['Medicine Theory', 'Medicine Clinicals'],
      'Surgery': ['Surgery Theory', 'Surgery Postings'],
      'Pediatrics': ['Pediatrics Theory', 'Pediatrics Ward'],
      'Obstetrics & Gynaecology': ['OBGYN Theory', 'OBGYN Postings'],
    };

    final subjectIds = <int>[];
    for (final deptName in subjectsData.keys) {
       final deptId = departmentIdMap[deptName]!;
       for (final subjectName in subjectsData[deptName]!) {
          final subject = Subject(name: subjectName, departmentId: deptId, requiredPercentage: 75);
          final subjectId = await db.insertSubject(subject);
          subjectIds.add(subjectId);

          int attendedClasses = 0;
          int totalClasses = 0;
          int recordCount = 20 + random.nextInt(11); // 20 to 30 records

          for (int i = 0; i < recordCount; i++) {
            final daysAgo = random.nextInt(90) + 3; // Records from 3 to 92 days ago
            final timestamp = DateTime.now().subtract(Duration(days: daysAgo, hours: random.nextInt(24)));
            final status = random.nextDouble() < 0.8 ? AttendanceStatus.attended : AttendanceStatus.missed;

            final record = AttendanceRecord(
              subjectId: subjectId,
              timestamp: timestamp,
              status: status,
              teacherId: teacherIds[random.nextInt(teacherIds.length)],
              modality: 'Lecture',
              remark: random.nextDouble() < 0.2 ? 'Discussed important topics' : null,
              classCount: 1,
            );

            await db.insertRecord(record);

            totalClasses += record.classCount;
            if (record.status == AttendanceStatus.attended) {
              attendedClasses += record.classCount;
            }
          }
          final finalSubject = Subject(
              id: subjectId,
              name: subjectName,
              departmentId: deptId,
              requiredPercentage: 75,
              attendedClasses: attendedClasses,
              totalClasses: totalClasses);
          await db.updateSubject(finalSubject);
       }
    }

    // 3. Generate Timetable
    for (int i = 0; i < subjectIds.length; i++) {
      if (i >= 14) break; // Schedule first 14 subjects for variety
      final subjectId = subjectIds[i];
      final day = (i % 5) + 1; // Monday to Friday
      final hour = 9 + (i % 8); // 9 AM to 4 PM

      final entry = TimetableEntry(
          subjectId: subjectId,
          dayOfWeek: day,
          startTime: '${hour.toString().padLeft(2, '0')}:00',
          endTime: '${(hour + 1).toString().padLeft(2, '0')}:00',
          teacherId: teacherIds[random.nextInt(teacherIds.length)]);
      await db.insertTimetableEntry(entry);
    }

    // 4. Generate Schedule Exceptions
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final recurringClassesForTomorrow = await db.getTimetableEntriesForDay(tomorrow.weekday);
    if (recurringClassesForTomorrow.isNotEmpty) {
      final classToCancel = recurringClassesForTomorrow.first;
      final cancelException = ScheduleException(
        date: tomorrow,
        status: ExceptionStatus.cancelled,
        timetableId: classToCancel.id,
      );
      await db.insertScheduleException(cancelException);
    }

    final dayAfterTomorrow = DateTime.now().add(const Duration(days: 2));
    final oneOffClass = ScheduleException(
        date: dayAfterTomorrow,
        status: ExceptionStatus.added,
        subjectId: subjectIds.first,
        startTime: '14:00',
        endTime: '16:00',
        teacherId: teacherIds.last);
    await db.insertScheduleException(oneOffClass);

    // 5. Refresh all providers to update the UI
    await subjectProvider.fetchSubjects();
    await teacherProvider.fetchAllData();
    await plannerProvider.loadInitialSchedule();
  }
}
