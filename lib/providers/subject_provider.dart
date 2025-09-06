import 'package:attendance_manager_app/repositories/subject_repository.dart';
import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../models/attendance_record.dart';
import '../models/subject.dart';

class SubjectProvider extends ChangeNotifier {
  final SubjectRepository _subjectRepository;
  final DatabaseHelper _dbHelper; // For local records

  List<Subject> _subjects = [];
  List<AttendanceRecord> _todaysRecordsCache = []; // Cache for today's records view

  List<Subject> get subjects => _subjects;
  List<AttendanceRecord> get todaysRecords => _todaysRecordsCache;

  SubjectProvider({
    required SubjectRepository subjectRepository,
    required DatabaseHelper dbHelper,
  })  : _subjectRepository = subjectRepository,
        _dbHelper = dbHelper;

  Future<void> fetchSubjects() async {
    _subjects = await _subjectRepository.getAllSubjects();
    await fetchTodaysRecords();
    notifyListeners();
  }

  Future<void> fetchTodaysRecords() async {
    _todaysRecordsCache = await _dbHelper.getRecordsForDate(DateTime.now());
    notifyListeners();
  }

  Future<int> addSubject(Subject subject) async {
    final id = await _subjectRepository.addSubject(subject);
    await fetchSubjects();
    return id;
  }

  Future<void> updateSubject(Subject subject) async {
    await _subjectRepository.updateSubject(subject);
    await fetchSubjects();
  }

  Future<void> deleteSubject(int subjectId) async {
    await _subjectRepository.deleteSubject(subjectId);
    await fetchSubjects();
  }

  Future<void> markAttendance(AttendanceRecord record) async {
    final subject = _subjects.firstWhere((s) => s.id == record.subjectId);

    // Update subject stats
    subject.totalClasses += record.classCount;
    if (record.status == AttendanceStatus.attended) {
      subject.attendedClasses += record.classCount;
    }

    await _subjectRepository.updateSubject(subject);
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
    await _subjectRepository.updateSubject(subject);
    await _dbHelper.updateRecord(newRecord);

    // 4. Refresh UI
    await fetchSubjects();
  }

  Future<List<AttendanceRecord>> getRecordsForSubject(int subjectId) async {
    return await _dbHelper.getRecordsForSubject(subjectId);
  }

  Future<List<Subject>> getSubjectsForDepartment(int departmentId) async {
    return await _subjectRepository.getSubjectsForDepartment(departmentId);
  }

  Future<void> deleteRecord(AttendanceRecord record) async {
    final subject = _subjects.firstWhere((s) => s.id == record.subjectId);
    subject.totalClasses -= record.classCount;
    if (record.status == AttendanceStatus.attended) {
      subject.attendedClasses -= record.classCount;
    }
    await _dbHelper.deleteRecord(record.id!);
    await _subjectRepository.updateSubject(subject);
    await fetchSubjects();
  }

  Future<void> clearAllData() async {
    await _dbHelper.clearAllData();
    _subjects = [];
    _todaysRecordsCache = [];
    notifyListeners();
  }
}
