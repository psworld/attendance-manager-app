import 'dart:math';

import 'package:attendance_manager_app/db/database_helper.dart';
import 'package:attendance_manager_app/models/attendance_record.dart';
import 'package:attendance_manager_app/models/department.dart';
import 'package:attendance_manager_app/models/schedule.dart';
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
  final DatabaseHelper dbHelper;

  TestDataService(this.subjectProvider, this.teacherProvider, this.plannerProvider, this.dbHelper);

  Future<void> generateAndInsertData() async {
    // Use providers to clear data, which correctly handles DB and state
    await subjectProvider.clearAllData();

    final db = dbHelper;
    final random = Random();

    final scheduleId = await db.insertSchedule(Schedule(name: 'MBBS Phase 3 Sample'));

    final modalities = ['Lecture', 'Practical', 'Seminar', 'Clinical', 'Lab'];
    for (final m in modalities) {
      await teacherProvider.addModalitySuggestion(m);
    }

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
    final teachersByDept = <int, List<int>>{};

    for (final deptName in departments.keys) {
      final deptId = await teacherProvider.addDepartment(Department(name: deptName));
      departmentIdMap[deptName] = deptId;
      teachersByDept[deptId] = [];
      for (final teacherName in departments[deptName]!) {
        final teacherId = await teacherProvider.addTeacher(Teacher(name: teacherName, departmentId: deptId));
        teachersByDept[deptId]!.add(teacherId);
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

    final subjectIdsByDept = <int, List<int>>{};

    for (final deptName in subjectsData.keys) {
       final deptId = departmentIdMap[deptName]!;
       subjectIdsByDept[deptId] = [];
       final teachersInDept = teachersByDept[deptId]!;

       for (final subjectName in subjectsData[deptName]!) {
          final subject = Subject(name: subjectName, departmentId: deptId, requiredPercentage: 75);
          final subjectId = await subjectProvider.addSubject(subject);
          subjectIdsByDept[deptId]!.add(subjectId);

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
              teacherId: teachersInDept[random.nextInt(teachersInDept.length)],
              modality: modalities[random.nextInt(modalities.length)],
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
          await subjectProvider.updateSubject(finalSubject);
       }
    }

    // 3. Generate Timetable
    int subjectCounter = 0;
    for(final deptId in subjectIdsByDept.keys) {
        final subjectsInDept = subjectIdsByDept[deptId]!;
        final teachersInDept = teachersByDept[deptId]!;
        for (final subjectId in subjectsInDept) {
            if(subjectCounter >= 14) break;
            final day = (subjectCounter % 5) + 1; // Monday to Friday
            final hour = 9 + (subjectCounter % 8); // 9 AM to 4 PM

            final entry = TimetableEntry(
                subjectId: subjectId,
                dayOfWeek: day,
                startTime: '${hour.toString().padLeft(2, '0')}:00',
                endTime: '${(hour + 1).toString().padLeft(2, '0')}:00',
                modality: modalities[random.nextInt(modalities.length)],
                teacherId: teachersInDept[random.nextInt(teachersInDept.length)],
                scheduleId: scheduleId);
            await db.insertTimetableEntry(entry);
            subjectCounter++;
        }
    }

    // 4. Generate Schedule Exceptions
    final allSubjectIds = subjectIdsByDept.values.expand((x) => x).toList();
    final allTeacherIds = teachersByDept.values.expand((x) => x).toList();

    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final recurringClassesForTomorrow = await db.getTimetableEntriesForDay(tomorrow.weekday, scheduleId);
    if (recurringClassesForTomorrow.isNotEmpty) {
      final classToCancel = recurringClassesForTomorrow.first;
      final cancelException = ScheduleException(
        date: tomorrow,
        status: ExceptionStatus.cancelled,
        timetableId: classToCancel.id,
        scheduleId: scheduleId,
      );
      await db.insertScheduleException(cancelException);
    }

    final dayAfterTomorrow = DateTime.now().add(const Duration(days: 2));
    final oneOffClass = ScheduleException(
        date: dayAfterTomorrow,
        status: ExceptionStatus.added,
        subjectId: allSubjectIds.first,
        startTime: '14:00',
        endTime: '16:00',
        modality: 'Special Lecture',
        teacherId: allTeacherIds.last,
        scheduleId: scheduleId);
    await db.insertScheduleException(oneOffClass);

    // 5. Refresh all providers to update the UI
    await subjectProvider.fetchSubjects();
    await teacherProvider.fetchAllData();
    await plannerProvider.loadInitialSchedule();
  }
}
