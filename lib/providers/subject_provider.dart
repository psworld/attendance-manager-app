import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../models/attendance_record.dart';
import '../models/department.dart';
import '../models/subject.dart';
import '../models/teacher.dart';

class SubjectProvider extends ChangeNotifier {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  List<Subject> _subjects = [];
  List<AttendanceRecord> _todaysRecordsCache = []; // Cache for today's records view

  List<Subject> get subjects => _subjects;
  List<AttendanceRecord> get todaysRecords => _todaysRecordsCache; 

  Future<void> fetchSubjects() async {
    _subjects = await _dbHelper.getAllSubjects();
    await fetchTodaysRecords();
    notifyListeners();
  }

  Future<void> fetchTodaysRecords() async {
    _todaysRecordsCache = await _dbHelper.getRecordsForDate(DateTime.now());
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

  Future<void> deleteSubject(int subjectId) async {
    await _dbHelper.deleteSubject(subjectId);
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

  Future<void> updateRecord(AttendanceRecord oldRecord, AttendanceRecord newRecord) async {
    final subject = _subjects.firstWhere((s) => s.id == newRecord.subjectId);

    // 1. Revert old stats
    subject.totalClasses -= oldRecord.classCount;
    if (oldRecord.status == AttendanceStatus.attended) {
      subject.attendedClasses -= oldRecord.classCount;
    }

    // 2. Apply new stats
    subject.totalClasses += newRecord.classCount;
    if (newRecord.status == AttendanceStatus.attended) {
      subject.attendedClasses += newRecord.classCount;
    }
    
    // 3. Update DB
    await _dbHelper.updateSubject(subject);
    await _dbHelper.updateRecord(newRecord);
    
    // 4. Refresh UI
    await fetchSubjects();
  }

  Future<List<AttendanceRecord>> getRecordsForSubject(int subjectId) async {
    return await _dbHelper.getRecordsForSubject(subjectId);
  }

  Future<List<Subject>> getSubjectsForDepartment(int departmentId) async {
    return await _dbHelper.getSubjectsForDepartment(departmentId);
  }

  Future<void> deleteRecord(AttendanceRecord record) async {
    final subject = _subjects.firstWhere((s) => s.id == record.subjectId);
    subject.totalClasses -= record.classCount;
    if (record.status == AttendanceStatus.attended) {
      subject.attendedClasses -= record.classCount;
    }
    await _dbHelper.deleteRecord(record.id!);
    await _dbHelper.updateSubject(subject);
    await fetchSubjects();
  }

  Future<void> clearAllData() async {
    await _dbHelper.clearAllData();
    _subjects = [];
    _todaysRecordsCache = [];
    notifyListeners();
  }

  Future<void> restoreData(
      List<Subject> newSubjects,
      List<Department> newDepartments,
      List<Teacher> newTeachers,
      List<AttendanceRecord> newRecords) async {
    await clearAllData(); // Clears DB and notifies listeners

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
