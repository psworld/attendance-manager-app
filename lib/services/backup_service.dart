import 'dart:convert';
import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../db/database_helper.dart';
import '../models/attendance_record.dart';
import '../models/department.dart';
import '../models/subject.dart';
import '../models/teacher.dart';
import '../providers/subject_provider.dart';
import '../providers/teacher_provider.dart';

class BackupService {
  final SubjectProvider subjectProvider;
  final TeacherProvider teacherProvider;

  BackupService(this.subjectProvider, this.teacherProvider);

  Future<void> backupData(BuildContext context) async {
    try {
      bool permissionGranted = false;
      if (Platform.isAndroid) {
        final deviceInfo = await DeviceInfoPlugin().androidInfo;
        if (deviceInfo.version.sdkInt >= 33) {
          permissionGranted = true;
        } else {
          permissionGranted = await Permission.storage.request().isGranted;
        }
      } else {
        permissionGranted = await Permission.storage.request().isGranted;
      }

      if (!permissionGranted) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Storage permission is required to create a backup.',
              ),
            ),
          );
        }
        return;
      }

      final subjects = subjectProvider.subjects;
      final departments = teacherProvider.departments;
      final teachers = teacherProvider.teachers;
      final allRecords = await DatabaseHelper.instance.getAllRecordsAsMaps();

      final backupData = {
        'subjects': subjects.map((s) => s.toJson()).toList(),
        'departments': departments.map((d) => d.toJson()).toList(),
        'teachers': teachers.map((t) => t.toJson()).toList(),
        'records': allRecords,
      };

      final jsonString = const JsonEncoder.withIndent('  ').convert(backupData);

      final directory = await getDownloadsDirectory();
      if (directory == null) {
        throw Exception('Could not access downloads directory.');
      }

      final timestamp = DateFormat('yyyy-MM-dd_HHmmss').format(DateTime.now());
      final fileName = 'attendance_backup_$timestamp.json';
      final file = File('${directory.path}/$fileName');
      await file.writeAsString(jsonString);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Backup saved to Downloads folder as $fileName'),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Backup failed: $e')));
      }
    }
  }

  Future<void> restoreData(BuildContext context) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result == null || result.files.single.path == null) {
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Restore cancelled.')));
        }
        return;
      }

      final file = File(result.files.single.path!);
      final jsonString = await file.readAsString();
      final data = jsonDecode(jsonString);

      // Clear all existing data
      await subjectProvider.clearAllData(); // This also clears DB

      // Restore departments and map old IDs to new IDs
      final Map<int, int> deptIdMap = {};
      final List<Department> departments = (data['departments'] as List)
          .map((d) => Department.fromJson(d))
          .toList();
      for (var dept in departments) {
        final oldId = dept.id!;
        dept.id = null;
        final newId = await teacherProvider.addDepartment(dept);
        deptIdMap[oldId] = newId;
      }

      // Restore teachers and map old IDs to new IDs
      final Map<int, int> teacherIdMap = {};
      final List<Teacher> teachers = (data['teachers'] as List)
          .map((t) => Teacher.fromJson(t))
          .toList();
      for (var teacher in teachers) {
        final oldId = teacher.id!;
        teacher.id = null;
        teacher.departmentId = deptIdMap[teacher.departmentId]!;
        // Use the provider to insert data, ensuring state consistency
        final newId = await teacherProvider.addTeacher(teacher);
        teacherIdMap[oldId] = newId;
      }

      // Restore subjects and map old IDs to new IDs
      final Map<int, int> subjectIdMap = {};
      final List<Subject> subjects = (data['subjects'] as List)
          .map((s) => Subject.fromJson(s))
          .toList();
      for (var subject in subjects) {
        final oldId = subject.id!;
        subject.id = null;
        final newId = await subjectProvider.addSubject(subject);
        subjectIdMap[oldId] = newId;
      }

      // Restore records with updated foreign keys
      final localDb = DatabaseHelper.instance;
      final List<AttendanceRecord> records = (data['records'] as List)
          .map((r) => AttendanceRecord.fromMap(r))
          .toList();
      for (var record in records) {
        record.id = null;
        record.subjectId = subjectIdMap[record.subjectId]!;
        if (record.teacherId != null) {
          record.teacherId = teacherIdMap[record.teacherId];
        }
        await localDb.insertRecord(record);
      }

      // Refresh providers with new data
      await subjectProvider.fetchSubjects();
      await teacherProvider.fetchAllData();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Data restored successfully.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Restore failed: $e')));
      }
    }
  }
}
