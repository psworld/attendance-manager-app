import 'dart:math';

import 'package:attendance_manager_app/db/database_helper.dart';
import 'package:attendance_manager_app/models/attendance_record.dart';
import 'package:attendance_manager_app/models/department.dart';
import 'package:attendance_manager_app/models/subject.dart';
import 'package:attendance_manager_app/models/teacher.dart';
import 'package:attendance_manager_app/providers/subject_provider.dart';
import 'package:attendance_manager_app/providers/teacher_provider.dart';

class TestDataService {
  final SubjectProvider subjectProvider;
  final TeacherProvider teacherProvider;

  TestDataService(this.subjectProvider, this.teacherProvider);

  Future<void> generateAndInsertData() async {
    final db = DatabaseHelper.instance;
    await db.clearAllData();

    final random = Random();

    // 1. Generate Departments
    final departments = [
      'Computer Science',
      'Mechanical Engineering',
      'Physics',
      'Mathematics',
      'Chemistry'
    ];
    final departmentIds = <int>[];
    for (final name in departments) {
      final id = await db.insertDepartment(Department(name: name));
      departmentIds.add(id);
    }

    // 2. Generate Teachers
    final teacherNames = [
      'Dr. Evelyn Reed',
      'Prof. Samuel Grant',
      'Dr. Clara Oswald',
      'Prof. Ian Chesterton',
      'Dr. Barbara Wright',
      'Prof. Alistair Gordon',
      'Dr. Elizabeth Shaw',
      'Prof. Jo Grant',
      'Dr. Sarah Jane Smith',
      'Prof. Romana Devi'
    ];
    final teacherIds = <int>[];
    for (final name in teacherNames) {
      final departmentId = departmentIds[random.nextInt(departmentIds.length)];
      final id =
          await db.insertTeacher(Teacher(name: name, departmentId: departmentId));
      teacherIds.add(id);
    }

    // 3. Generate Subjects and Attendance Records
    final subjectNames = [
      'Data Structures & Algorithms',
      'Thermodynamics',
      'Quantum Mechanics',
      'Calculus III',
      'Organic Chemistry',
      'Operating Systems',
      'Fluid Dynamics',
      'Electromagnetism',
      'Linear Algebra',
      'Inorganic Chemistry',
      'Database Management',
      'Machine Design',
      'Classical Mechanics',
      'Differential Equations',
      'Physical Chemistry',
      'Computer Networks',
      'Heat Transfer',
      'Statistical Physics',
      'Abstract Algebra',
      'Analytical Chemistry'
    ];

    final modalities = [
      'Lecture',
      'Seminar',
      'SGD',
      'SDL',
      'Practical',
      'Other'
    ];
    final remarks = [
      'Reviewed Chapter 3.',
      'Lab experiment #5 completed.',
      'Mid-term review session.',
      'Group discussion on quantum states.',
      'Practical demo of titration.',
      'Pop quiz on last lecture.'
    ];

    for (final name in subjectNames) {
      // Insert subject with initial zero counts
      final subject = Subject(name: name, requiredPercentage: 75);
      final subjectId = await db.insertSubject(subject);

      int attendedClasses = 0;
      int totalClasses = 0;
      int recordCount = 20 + random.nextInt(11); // 20 to 30 records

      for (int i = 0; i < recordCount; i++) {
        final daysAgo = random.nextInt(90);
        final timestamp = DateTime.now()
            .subtract(Duration(days: daysAgo, hours: random.nextInt(24)));
        final status = random.nextDouble() < 0.8
            ? AttendanceStatus.attended
            : AttendanceStatus.missed;

        final record = AttendanceRecord(
          subjectId: subjectId,
          timestamp: timestamp,
          status: status,
          teacherId: teacherIds[random.nextInt(teacherIds.length)],
          modality: modalities[random.nextInt(modalities.length)],
          remark:
              random.nextDouble() < 0.3 ? remarks[random.nextInt(remarks.length)] : null,
          classCount: 1,
        );

        await db.insertRecord(record);

        totalClasses += record.classCount;
        if (record.status == AttendanceStatus.attended) {
          attendedClasses += record.classCount;
        }
      }

      // Update the subject with final attendance counts
      final finalSubject = Subject(
          id: subjectId,
          name: name,
          requiredPercentage: 75,
          attendedClasses: attendedClasses,
          totalClasses: totalClasses);
      await db.updateSubject(finalSubject);
    }

    // 4. Refresh providers to update the UI
    await subjectProvider.fetchSubjects();
    await teacherProvider.fetchAllData();
  }
}
