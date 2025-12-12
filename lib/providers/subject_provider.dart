import 'package:attendance_manager_app/repositories/subject_repository.dart';
import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../models/attendance_record.dart';
import '../models/subject.dart';

class SubjectProvider extends ChangeNotifier {
  final SubjectRepository _subjectRepository;
  final DatabaseHelper? _dbHelper; // Now nullable

  List<Subject> _subjects = [];
  List<AttendanceRecord> _todaysRecordsCache = [];

  List<Subject> get subjects => _subjects;
  List<AttendanceRecord> get todaysRecords => _todaysRecordsCache;

  SubjectProvider({
    required SubjectRepository subjectRepository,
    required DatabaseHelper? dbHelper,
  }) : _subjectRepository = subjectRepository,
       _dbHelper = dbHelper {
    // Initial fetch is now triggered by the ProxyProvider update
    if (_dbHelper != null) {
      fetchSubjects();
    }
  }

  void clearData() {
    _subjects = [];
    _todaysRecordsCache = [];
    notifyListeners();
  }

  Future<void> fetchSubjects() async {
    if (_dbHelper == null) return;
    _subjects = await _subjectRepository.getAllSubjects();
    await fetchTodaysRecords();
    notifyListeners();
  }

  Future<void> fetchTodaysRecords() async {
    if (_dbHelper == null) return;
    _todaysRecordsCache = await _dbHelper.getRecordsForDate(DateTime.now());
    notifyListeners();
  }

  Future<int> addSubject(Subject subject) async {
    if (_dbHelper == null) throw Exception('Database not initialized');
    final id = await _subjectRepository.addSubject(subject);
    await fetchSubjects();
    return id;
  }

  Future<void> updateSubject(Subject subject) async {
    if (_dbHelper == null) return;
    await _subjectRepository.updateSubject(subject);
    await fetchSubjects();
  }

  Future<void> deleteSubject(int subjectId) async {
    if (_dbHelper == null) return;
    await _subjectRepository.deleteSubject(subjectId);
    await fetchSubjects();
  }

  Future<void> markAttendance(AttendanceRecord record) async {
    if (_dbHelper == null) return;
    final subject = _subjects.firstWhere((s) => s.id == record.subjectId);

    if (record.status == AttendanceStatus.canceled) {
      subject.canceledClasses += record.classCount;
    } else {
      subject.totalClasses += record.classCount;
      if (record.status == AttendanceStatus.attended) {
        subject.attendedClasses += record.classCount;
      }
    }

    await _subjectRepository.updateSubject(subject);
    await _dbHelper.insertRecord(record);
    await fetchSubjects();
  }

  Future<void> updateRecord(
    AttendanceRecord oldRecord,
    AttendanceRecord newRecord,
  ) async {
    if (_dbHelper == null) return;

    // Case 1: The subject has NOT changed.
    if (oldRecord.subjectId == newRecord.subjectId) {
      final subject = _subjects.firstWhere((s) => s.id == newRecord.subjectId);

      // Revert old values
      if (oldRecord.status == AttendanceStatus.canceled) {
        subject.canceledClasses -= oldRecord.classCount;
      } else {
        subject.totalClasses -= oldRecord.classCount;
        if (oldRecord.status == AttendanceStatus.attended) {
          subject.attendedClasses -= oldRecord.classCount;
        }
      }

      // Apply new values
      if (newRecord.status == AttendanceStatus.canceled) {
        subject.canceledClasses += newRecord.classCount;
      } else {
        subject.totalClasses += newRecord.classCount;
        if (newRecord.status == AttendanceStatus.attended) {
          subject.attendedClasses += newRecord.classCount;
        }
      }

      await _subjectRepository.updateSubject(subject);
    }
    // Case 2: The subject HAS changed.
    else {
      final oldSubject = _subjects.firstWhere(
        (s) => s.id == oldRecord.subjectId,
      );
      final newSubject = _subjects.firstWhere(
        (s) => s.id == newRecord.subjectId,
      );

      // Revert stats from the old subject
      if (oldRecord.status == AttendanceStatus.canceled) {
        oldSubject.canceledClasses -= oldRecord.classCount;
      } else {
        oldSubject.totalClasses -= oldRecord.classCount;
        if (oldRecord.status == AttendanceStatus.attended) {
          oldSubject.attendedClasses -= oldRecord.classCount;
        }
      }

      // Apply stats to the new subject
      if (newRecord.status == AttendanceStatus.canceled) {
        newSubject.canceledClasses += newRecord.classCount;
      } else {
        newSubject.totalClasses += newRecord.classCount;
        if (newRecord.status == AttendanceStatus.attended) {
          newSubject.attendedClasses += newRecord.classCount;
        }
      }

      // Update both subjects in the database
      await _subjectRepository.updateSubject(oldSubject);
      await _subjectRepository.updateSubject(newSubject);
    }

    await _dbHelper.updateRecord(newRecord);
    await fetchSubjects(); // This refreshes everything
  }

  Future<List<AttendanceRecord>> getRecordsForSubject(int subjectId) async {
    if (_dbHelper == null) return [];
    return await _dbHelper.getRecordsForSubject(subjectId);
  }

  Future<List<Subject>> getSubjectsForDepartment(int departmentId) async {
    if (_dbHelper == null) return [];
    return await _subjectRepository.getSubjectsForDepartment(departmentId);
  }

  Future<void> deleteRecord(AttendanceRecord record) async {
    if (_dbHelper == null) return;
    final subject = _subjects.firstWhere((s) => s.id == record.subjectId);
    if (record.status == AttendanceStatus.canceled) {
      subject.canceledClasses -= record.classCount;
    } else {
      subject.totalClasses -= record.classCount;
      if (record.status == AttendanceStatus.attended) {
        subject.attendedClasses -= record.classCount;
      }
    }
    await _dbHelper.deleteRecord(record.id!);
    await _subjectRepository.updateSubject(subject);
    await fetchSubjects();
  }

  Future<void> clearAllData() async {
    if (_dbHelper == null) return;
    await _dbHelper.clearAllData();
    clearData();
  }
}
