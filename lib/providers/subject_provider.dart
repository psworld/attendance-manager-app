import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../models/attendance_record.dart';
import '../models/department.dart';
import '../models/subject.dart';
import '../models/teacher.dart';

class SubjectProvider extends ChangeNotifier {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  List<Subject> _subjects = [];
  List<AttendanceRecord> _allRecordsCache = []; // Cache for today's records view

  List<Subject> get subjects => _subjects;
  List<AttendanceRecord> get allRecords => _allRecordsCache; // Temporary for home screen

  Future<void> fetchSubjects() async {
    _subjects = await _dbHelper.getAllSubjects();
    // Also fetch all records for the home screen view
    _allRecordsCache = await _dbHelper.getRecordsForDate(DateTime.now());
    notifyListeners();
  }

  Future<void> addSubject(Subject subject) async {
    await _dbHelper.insertSubject(subject);
    await fetchSubjects();
  }

  Future<void> updateSubject(Subject subject) async {
    await _dbHelper.updateSubject(subject);
    await fetchSubjects();
  }

  Future<void> markAttendance(AttendanceRecord record) async {
    final subject = _subjects.firstWhere((s) => s.id == record.subjectId);

    // Update subject stats
    subject.totalClasses += record.classCount;
    if (record.status == AttendanceStatus.attended) {
      subject.attendedClasses += record.classCount;
    }

    await _dbHelper.updateSubject(subject);
    await _dbHelper.insertRecord(record);
    await fetchSubjects(); // This will refresh subjects and today's records
  }

  Future<List<AttendanceRecord>> getRecordsForSubject(int subjectId) async {
    return await _dbHelper.getRecordsForSubject(subjectId);
  }

  Future<void> deleteRecord(AttendanceRecord record) async {
    final subject = _subjects.firstWhere((s) => s.id == record.subjectId);
    subject.totalClasses -= record.classCount;
    if (record.status == AttendanceStatus.attended) {
      subject.attendedClasses -= record.classCount;
    }
    await _dbHelper.deleteRecord(record.id!);
    await _dbHelper.updateSubject(subject);
    notifyListeners();
  }

  Future<void> clearAllData() async {
    await _dbHelper.clearAllData();
    _subjects = [];
    _allRecordsCache = [];
    notifyListeners();
  }

  Future<void> restoreData(
      List<Subject> newSubjects,
      List<Department> newDepartments,
      List<Teacher> newTeachers,
      List<AttendanceRecord> newRecords) async {
    await clearAllData(); // Clears DB and notifies listeners

    // This is a simplified restore. The more robust logic is in BackupService.
    final db = DatabaseHelper.instance;
    for (var dept in newDepartments) {
      await db.insertDepartment(dept);
    }
    for (var teacher in newTeachers) {
      await db.insertTeacher(teacher);
    }
    for (var subject in newSubjects) {
      await db.insertSubject(subject);
    }
    for (var record in newRecords) {
      await db.insertRecord(record);
    }

    await fetchSubjects();
  }
}
