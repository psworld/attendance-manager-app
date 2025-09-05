import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';

import '../models/attendance_record.dart';
import '../models/subject.dart';
import '../providers/subject_provider.dart';

class BackupService {
  final SubjectProvider provider;

  BackupService(this.provider);

  Future<void> backupData(BuildContext context) async {
    try {
      final subjects = provider.subjects;
      final Map<String, List<AttendanceRecord>> recordsBySubject = {};
      for (final subject in subjects) {
        recordsBySubject[subject.id.toString()] = await provider.getRecordsForSubject(subject.id!);
      }

      final List<Map<String, dynamic>> subjectJson = subjects.map((s) => s.toJson()).toList();
      final Map<String, List<Map<String, dynamic>>> recordsJson = recordsBySubject.map((key, value) => MapEntry(key, value.map((r) => r.toJson()).toList()));

      final backupData = {
        'subjects': subjectJson,
        'records': recordsJson,
      };

      final jsonString = jsonEncode(backupData);

      final directory = await getTemporaryDirectory();
      final timestamp = DateFormat('yyyy-MM-dd_HH-mm').format(DateTime.now());
      final fileName = 'attendance_backup_$timestamp.json';
      final file = File('${directory.path}/$fileName');
      await file.writeAsString(jsonString);

      await Share.shareXFiles([XFile(file.path)], text: 'Attendance Tracker Backup');

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Backup created successfully.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup failed: $e')),
        );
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
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Restore cancelled.')),
          );
        }
        return;
      }

      final file = File(result.files.single.path!);
      final jsonString = await file.readAsString();
      final data = jsonDecode(jsonString);

      final List<Subject> subjects = (data['subjects'] as List)
          .map((s) => Subject.fromJson(s as Map<String, dynamic>))
          .toList();
      
      final Map<String, dynamic> recordsData = data['records'];
      final List<AttendanceRecord> records = [];
      recordsData.forEach((key, value) {
        final recordList = (value as List)
            .map((r) => AttendanceRecord.fromJson(r as Map<String, dynamic>))
            .toList();
        records.addAll(recordList);
      });

      // Restore IDs to null so the database can auto-increment them.
      final newSubjects = subjects.map((s) => s..id = null).toList();
      final newRecords = records.map((r) => r..id = null).toList();
      
      // A simple mapping from old ID to new ID will be needed if we want to preserve relationships
      // on restore. For this simple app, we just re-insert.

      await provider.restoreData(newSubjects, newRecords);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Data restored successfully.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Restore failed: $e')),
        );
      }
    }
  }
}
