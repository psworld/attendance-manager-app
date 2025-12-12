import 'dart:convert';
import 'dart:io';
import 'package:attendance_manager_app/models/schedule.dart';
import 'package:attendance_manager_app/models/schedule_exception.dart';
import 'package:attendance_manager_app/models/timetable_entry.dart';
import 'package:attendance_manager_app/providers/planner_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../db/database_helper.dart';
import '../models/attendance_record.dart';
import '../models/department.dart';
import '../models/subject.dart';
import '../models/teacher.dart';
import '../providers/subject_provider.dart';
import '../providers/teacher_provider.dart';

const String _activeSchedulePrefKey = 'active_schedule_id';

class BackupService {
  final SubjectProvider subjectProvider;
  final TeacherProvider teacherProvider;
  final PlannerProvider plannerProvider;
  final DatabaseHelper dbHelper;

  BackupService(
    this.subjectProvider,
    this.teacherProvider,
    this.plannerProvider,
    this.dbHelper,
  );

  Future<void> backupData(BuildContext context) async {
    try {
      final allDbData = await dbHelper.getAllDataForBackup();
      final prefs = await SharedPreferences.getInstance();
      final activeScheduleId = prefs.getInt(_activeSchedulePrefKey);

      final backupData = {
        'database': allDbData,
        'preferences': {'active_schedule_id': activeScheduleId},
      };

      final jsonString = const JsonEncoder.withIndent('  ').convert(backupData);
      // **FIX**: Convert the JSON string to bytes (Uint8List) before saving.
      final Uint8List fileBytes = Uint8List.fromList(utf8.encode(jsonString));

      final timestamp = DateFormat('yyyy-MM-dd_HHmmss').format(DateTime.now());
      final fileName = 'attendance_backup_$timestamp.json';

      // **FIX**: Pass the bytes directly to the saveFile method for mobile platforms.
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Save Attendance Backup',
        fileName: fileName,
        bytes: kIsWeb
            ? null
            : fileBytes, // On web, we can't save bytes directly this way, but on mobile this is required.
      );

      // For web, if path is null it means we need to handle the download differently
      // For mobile, if path is null, the user cancelled.
      if (path == null && !kIsWeb) {
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Backup cancelled.')));
        }
        return;
      }

      // **FIX**: On desktop, the file is created but empty, so we still need to write to it.
      // On mobile, the file is already saved with content, so 'path' might be null but the operation is complete.
      if (path != null) {
        // This will primarily run on desktop
        final file = File(path);
        await file.writeAsBytes(fileBytes);
      }

      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Backup saved as $fileName')));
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

      if (result == null) {
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Restore cancelled.')));
        }
        return;
      }

      Uint8List? fileBytes = result.files.single.bytes;
      String jsonString;
      if (fileBytes != null) {
        jsonString = utf8.decode(fileBytes);
      } else {
        final path = result.files.single.path!;
        jsonString = await File(path).readAsString();
      }

      final data = jsonDecode(jsonString);
      final dbData = data['database'] as Map<String, dynamic>;
      final prefsData = data['preferences'] as Map<String, dynamic>;

      // Clear all existing data first
      await dbHelper.clearAllData();
      final db = await dbHelper.database;

      // Declare maps outside the transaction scope
      final deptIdMap = <int, int>{};
      final scheduleIdMap = <int, int>{};
      final teacherIdMap = <int, int>{};
      final subjectIdMap = <int, int>{};
      final timetableIdMap = <int, int>{};
      final scheduleExceptionIdMap = <int, int>{};

      await db.transaction((txn) async {
        // Restore departments
        for (var row in (dbData[DatabaseHelper.tableDepartments] as List)) {
          final oldId = row['id'];
          final newDept = Department.fromMap(row)..id = null;
          final newId = await txn.insert(
            DatabaseHelper.tableDepartments,
            newDept.toMap(),
          );
          deptIdMap[oldId] = newId;
        }

        // Restore modality suggestions
        for (var row
            in (dbData[DatabaseHelper.tableModalitySuggestions] as List)) {
          await txn.insert(
            DatabaseHelper.tableModalitySuggestions,
            row as Map<String, Object?>,
          );
        }

        // Restore schedules
        await txn.delete(
          DatabaseHelper.tableSchedules,
        ); // Delete default schedule
        for (var row in (dbData[DatabaseHelper.tableSchedules] as List)) {
          final oldId = row['id'];
          final newSchedule = Schedule.fromMap(row)..id = null;
          final newId = await txn.insert(
            DatabaseHelper.tableSchedules,
            newSchedule.toMap(),
          );
          scheduleIdMap[oldId] = newId;
        }

        // Restore teachers
        for (var row in (dbData[DatabaseHelper.tableTeachers] as List)) {
          final oldId = row['id'];
          final newTeacher = Teacher.fromMap(row)
            ..id = null
            ..departmentId = deptIdMap[row['departmentId']]!;
          final newId = await txn.insert(
            DatabaseHelper.tableTeachers,
            newTeacher.toMap(),
          );
          teacherIdMap[oldId] = newId;
        }

        // Restore subjects
        for (var row in (dbData[DatabaseHelper.tableSubjects] as List)) {
          final oldId = row['id'];
          final newSubject = Subject.fromMap(row)
            ..id = null
            ..departmentId = deptIdMap[row['departmentId']]!;
          final newId = await txn.insert(
            DatabaseHelper.tableSubjects,
            newSubject.toMap(),
          );
          subjectIdMap[oldId] = newId;
        }

        // Restore timetable
        for (var row in (dbData[DatabaseHelper.tableTimetable] as List)) {
          final oldId = row['id'];
          final oldEntry = TimetableEntry.fromMap(row);
          final newEntry = TimetableEntry(
            subjectId: subjectIdMap[oldEntry.subjectId]!,
            dayOfWeek: oldEntry.dayOfWeek,
            startTime: oldEntry.startTime,
            endTime: oldEntry.endTime,
            teacherId: oldEntry.teacherId == null
                ? null
                : teacherIdMap[oldEntry.teacherId],
            modality: oldEntry.modality,
            scheduleId: scheduleIdMap[oldEntry.scheduleId]!,
          );
          final newId = await txn.insert(
            DatabaseHelper.tableTimetable,
            newEntry.toMap(),
          );
          timetableIdMap[oldId] = newId;
        }

        // Restore schedule exceptions
        for (var row
            in (dbData[DatabaseHelper.tableScheduleExceptions] as List)) {
          final oldId = row['id'];
          final oldException = ScheduleException.fromMap(row);
          final newException = ScheduleException(
            date: oldException.date,
            status: oldException.status,
            scheduleId: scheduleIdMap[oldException.scheduleId]!,
            timetableId: oldException.timetableId == null
                ? null
                : timetableIdMap[oldException.timetableId],
            subjectId: oldException.subjectId == null
                ? null
                : subjectIdMap[oldException.subjectId],
            startTime: oldException.startTime,
            endTime: oldException.endTime,
            teacherId: oldException.teacherId == null
                ? null
                : teacherIdMap[oldException.teacherId],
            modality: oldException.modality,
          );
          final newId = await txn.insert(
            DatabaseHelper.tableScheduleExceptions,
            newException.toMap(),
          );
          scheduleExceptionIdMap[oldId] = newId;
        }

        // Restore records
        for (var row in (dbData[DatabaseHelper.tableRecords] as List)) {
          final oldRecord = AttendanceRecord.fromMap(row);
          final newRecord = AttendanceRecord(
            subjectId: subjectIdMap[oldRecord.subjectId]!,
            timestamp: oldRecord.timestamp,
            status: oldRecord.status,
            remark: oldRecord.remark,
            teacherId: oldRecord.teacherId == null
                ? null
                : teacherIdMap[oldRecord.teacherId],
            modality: oldRecord.modality,
            classCount: oldRecord.classCount,
            objective: oldRecord.objective,
            startTime: oldRecord.startTime,
            endTime: oldRecord.endTime,
            timetableEntryId: oldRecord.timetableEntryId == null
                ? null
                : timetableIdMap[oldRecord.timetableEntryId],
            scheduleExceptionId: oldRecord.scheduleExceptionId == null
                ? null
                : scheduleExceptionIdMap[oldRecord.scheduleExceptionId],
          );
          await txn.insert(DatabaseHelper.tableRecords, newRecord.toMap());
        }
      });

      // Restore preferences
      final oldActiveScheduleId = prefsData['active_schedule_id'];
      if (oldActiveScheduleId != null &&
          scheduleIdMap.containsKey(oldActiveScheduleId)) {
        final newActiveScheduleId = scheduleIdMap[oldActiveScheduleId];
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt(_activeSchedulePrefKey, newActiveScheduleId!);
      }

      // Refresh providers with new data
      await teacherProvider.fetchAllData();
      await subjectProvider.fetchSubjects();
      await plannerProvider.loadInitialSchedule();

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
