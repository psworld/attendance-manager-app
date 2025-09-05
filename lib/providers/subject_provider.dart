import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../models/attendance_record.dart';
import '../models/subject.dart';

class SubjectProvider extends ChangeNotifier {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  List<Subject> _subjects = [];

  List<Subject> get subjects => _subjects;

  Future<void> fetchSubjects() async {
    _subjects = await _dbHelper.getAllSubjects();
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

  Future<void> deleteSubject(int id) async {
    await _dbHelper.deleteSubject(id);
    await fetchSubjects();
  }

  Future<void> markAttendance(
      int subjectId, AttendanceStatus status) async {
    final subject = _subjects.firstWhere((s) => s.id == subjectId);
    subject.totalClasses++;
    if (status == AttendanceStatus.attended) {
      subject.attendedClasses++;
    }
    await _dbHelper.updateSubject(subject);
    await _dbHelper.insertRecord(AttendanceRecord(
      subjectId: subjectId,
      timestamp: DateTime.now(),
      status: status,
    ));
    notifyListeners();
  }

  Future<List<AttendanceRecord>> getRecordsForSubject(int subjectId) async {
    return await _dbHelper.getRecordsForSubject(subjectId);
  }

  Future<void> deleteRecord(AttendanceRecord record) async {
    final subject = _subjects.firstWhere((s) => s.id == record.subjectId);
    subject.totalClasses--;
    if (record.status == AttendanceStatus.attended) {
      subject.attendedClasses--;
    }
    await _dbHelper.deleteRecord(record.id!);
    await _dbHelper.updateSubject(subject);
    notifyListeners();
  }

  Future<void> restoreData(
      List<Subject> newSubjects,
      List<AttendanceRecord> newRecords,
      ) async {
    await _dbHelper.clearAllData();
    for (var subject in newSubjects) {
      await _dbHelper.insertSubject(subject);
    }
    for (var record in newRecords) {
      await _dbHelper.insertRecord(record);
    }
    await fetchSubjects();
  }
}
