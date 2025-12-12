import 'dart:convert';
import 'dart:io';
import 'package:attendance_manager_app/providers/planner_provider.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../db/database_helper.dart';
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
      var activeScheduleId = prefs.getInt(_activeSchedulePrefKey);

      // Sanitize: If activeScheduleId refers to a non-existent schedule, don't back it up as is
      final schedules = allDbData[DatabaseHelper.tableSchedules] as List;
      final scheduleIds = schedules.map((s) => s['id']).toSet();
      if (!scheduleIds.contains(activeScheduleId)) {
        activeScheduleId = null;
      }

      final dataToBackup = {
        'database': allDbData,
        'preferences': {'active_schedule_id': activeScheduleId},
      };

      // Create checksum
      final jsonForChecksum = jsonEncode(dataToBackup);
      final checksum = sha256.convert(utf8.encode(jsonForChecksum)).toString();

      final packageInfo = await PackageInfo.fromPlatform();

      // Final backup structure
      final backupFileContent = {
        'metadata': {
          'version': 1,
          'timestamp': DateTime.now().toIso8601String(),
          'appVersion': packageInfo.version,
          'buildNumber': packageInfo.buildNumber,
        },
        'data': dataToBackup,
        'checksum': checksum,
      };

      final jsonString = const JsonEncoder.withIndent(
        '  ',
      ).convert(backupFileContent);
      final Uint8List fileBytes = Uint8List.fromList(utf8.encode(jsonString));

      final timestamp = DateFormat('yyyy-MM-dd_HHmmss').format(DateTime.now());
      final fileName = 'attendance_backup_$timestamp.json';

      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Save Attendance Backup',
        fileName: fileName,
        bytes: fileBytes,
      );

      if (path == null && !kIsWeb) {
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Backup cancelled.')));
        }
        return;
      }

      if (path != null) {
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

      final decoded = jsonDecode(jsonString);
      Map<String, dynamic> dataToRestore;

      // Check format
      if (decoded is Map<String, dynamic> &&
          decoded.containsKey('metadata') &&
          decoded.containsKey('checksum')) {
        // New format
        final dataSection = decoded['data'];
        final storedChecksum = decoded['checksum'];

        // Verify Checksum
        final jsonForCalculation = jsonEncode(dataSection);
        final calculatedChecksum = sha256
            .convert(utf8.encode(jsonForCalculation))
            .toString();

        if (storedChecksum != calculatedChecksum) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Error: File corrupted (Checksum mismatch).'),
                backgroundColor: Colors.red,
              ),
            );
          }
          return;
        }
        dataToRestore = dataSection as Map<String, dynamic>;
      } else {
        // Legacy format
        // Assuming the root object is the data
        dataToRestore = decoded as Map<String, dynamic>;
      }

      final dbData = dataToRestore['database'] as Map<String, dynamic>;
      final prefsData = dataToRestore['preferences'] as Map<String, dynamic>;

      // Perform atomic restore
      final scheduleIdMap = await dbHelper.restoreBackup(dbData);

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
