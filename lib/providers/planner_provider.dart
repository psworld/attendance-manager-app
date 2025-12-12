import 'package:attendance_manager_app/models/attendance_record.dart';
import 'package:attendance_manager_app/models/schedule.dart';
import 'package:attendance_manager_app/models/schedule_exception.dart';
import 'package:attendance_manager_app/models/scheduled_class_view.dart';
import 'package:attendance_manager_app/models/timetable_entry.dart';
import 'package:attendance_manager_app/repositories/subject_repository.dart';
import 'package:attendance_manager_app/repositories/teacher_repository.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../db/database_helper.dart';

const String _activeSchedulePrefKey = 'active_schedule_id';

class PlannerProvider extends ChangeNotifier {
  final DatabaseHelper? _dbHelper; // Now nullable
  final SubjectRepository _subjectRepository;
  final TeacherRepository _teacherRepository;

  List<ScheduledClassView> _upcomingClasses = [];
  List<TimetableEntry> _timetable = [];
  int _loadedDays = 0;
  bool _isLoading = false;

  List<Schedule> _schedules = [];
  int? _activeScheduleId;

  List<ScheduledClassView> get upcomingClasses => _upcomingClasses;
  List<TimetableEntry> get timetable => _timetable;
  bool get isLoading => _isLoading;
  List<Schedule> get schedules => _schedules;
  int? get activeScheduleId => _activeScheduleId;
  DatabaseHelper? get dbHelper => _dbHelper;

  PlannerProvider({
    required DatabaseHelper? dbHelper,
    required SubjectRepository subjectRepository,
    required TeacherRepository teacherRepository,
  }) : _dbHelper = dbHelper,
       _subjectRepository = subjectRepository,
       _teacherRepository = teacherRepository {
    if (_dbHelper != null) {
      _initialize();
    }
  }

  void clearData() {
    _upcomingClasses = [];
    _timetable = [];
    _schedules = [];
    _activeScheduleId = null;
    _loadedDays = 0;
    notifyListeners();
  }

  Future<void> _initialize() async {
    if (_dbHelper == null) return;
    final prefsFuture = SharedPreferences.getInstance();
    final schedulesFuture = _dbHelper.getAllSchedules();

    final prefs = await prefsFuture;
    _schedules = await schedulesFuture;

    if (_schedules.isNotEmpty) {
      final savedId = prefs.getInt(_activeSchedulePrefKey);

      if (savedId != null && _schedules.any((s) => s.id == savedId)) {
        _activeScheduleId = savedId;
      } else {
        _activeScheduleId = _schedules.first.id;
      }
      await loadInitialSchedule();
    } else {
      notifyListeners();
    }
  }

  Future<void> setActiveSchedule(int scheduleId) async {
    if (_activeScheduleId == scheduleId || _dbHelper == null) return;

    _activeScheduleId = scheduleId;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_activeSchedulePrefKey, scheduleId);

    await loadInitialSchedule();
    notifyListeners();
  }

  Future<void> fetchSchedules() async {
    if (_dbHelper == null) return;
    _schedules = await _dbHelper.getAllSchedules();
    notifyListeners();
  }

  Future<void> addSchedule(String name) async {
    if (_dbHelper == null) return;
    final newSchedule = Schedule(name: name);
    final id = await _dbHelper.insertSchedule(newSchedule);
    await fetchSchedules();
    await setActiveSchedule(id);
  }

  Future<void> updateSchedule(Schedule schedule) async {
    if (_dbHelper == null) return;
    await _dbHelper.updateSchedule(schedule);
    await fetchSchedules();
  }

  Future<void> deleteSchedule(int id) async {
    if (_dbHelper == null) return;
    final wasActive = _activeScheduleId == id;
    await _dbHelper.deleteSchedule(id);
    await fetchSchedules();

    if (wasActive) {
      if (_schedules.isNotEmpty) {
        await setActiveSchedule(_schedules.first.id!);
      } else {
        _activeScheduleId = null;
        _upcomingClasses = [];
        _timetable = [];
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_activeSchedulePrefKey);
        notifyListeners();
      }
    }
  }

  Future<void> fetchTimetable() async {
    if (_activeScheduleId == null || _dbHelper == null) return;
    _timetable = await _dbHelper.getAllTimetableEntries(_activeScheduleId!);
    notifyListeners();
  }

  Future<void> loadInitialSchedule() async {
    if (_activeScheduleId == null || _dbHelper == null) {
      _upcomingClasses = [];
      _timetable = [];
      notifyListeners();
      return;
    }
    _loadedDays = 0;
    _upcomingClasses = [];
    await fetchTimetable();
    await loadNextDays(3);
  }

  Future<void> loadNextDays(int days) async {
    if (_isLoading || _activeScheduleId == null || _dbHelper == null) return;

    _isLoading = true;
    notifyListeners();

    final now = DateTime.now();
    for (int i = 0; i < days; i++) {
      final dateToLoad = DateTime(
        now.year,
        now.month,
        now.day,
      ).add(Duration(days: _loadedDays));
      final newClasses = await _getCombinedScheduleForDate(dateToLoad);
      _upcomingClasses.addAll(newClasses);
      _loadedDays++;
    }

    _upcomingClasses.sort((a, b) {
      final dateComp = a.date.compareTo(b.date);
      if (dateComp != 0) return dateComp;
      return a.startTime.compareTo(b.startTime);
    });

    _isLoading = false;
    notifyListeners();
  }

  Future<List<ScheduledClassView>> _getCombinedScheduleForDate(
    DateTime date,
  ) async {
    if (_activeScheduleId == null || _dbHelper == null) return [];

    final allSubjects = await _subjectRepository.getAllSubjects();
    final allTeachers = await _teacherRepository.getAllTeachers();
    final subjectMap = {for (var s in allSubjects) s.id: s};
    final teacherMap = {for (var t in allTeachers) t.id: t};

    final recordsForDate = await _dbHelper.getRecordsForDate(date);

    // Also fetch today's records if we are checking a future date. This is a
    // workaround for cases where attendance is marked in advance but incorrectly
    // timestamped with DateTime.now(). This ensures the upcoming class is still
    // correctly filtered from the list.
    final today = DateTime.now();
    final isCheckingToday =
        date.year == today.year &&
        date.month == today.month &&
        date.day == today.day;

    List<AttendanceRecord> relevantRecords = List.of(recordsForDate);
    if (!isCheckingToday) {
      final recordsForToday = await _dbHelper.getRecordsForDate(today);
      relevantRecords.addAll(recordsForToday);
    }

    final recurringEntries = await _dbHelper.getTimetableEntriesForDay(
      date.weekday,
      _activeScheduleId!,
    );

    final exceptions = await _dbHelper.getScheduleExceptionsForDateRange(
      date,
      date,
      _activeScheduleId!,
    );
    final cancelledIds = exceptions
        .where((e) => e.status == ExceptionStatus.cancelled)
        .map((e) => e.timetableId)
        .toSet();

    final schedule = <ScheduledClassView>[];

    for (final entry in recurringEntries) {
      if (cancelledIds.contains(entry.id)) continue;

      // Check if a record exists, first by ID, then by fallback details for malformed records.
      bool alreadyRecorded = relevantRecords.any(
        (record) =>
            (record.timetableEntryId != null &&
                record.timetableEntryId == entry.id) ||
            (record.timetableEntryId == null &&
                record.subjectId == entry.subjectId &&
                record.startTime == entry.startTime),
      );

      if (alreadyRecorded) continue;

      if (subjectMap.containsKey(entry.subjectId)) {
        schedule.add(
          ScheduledClassView(
            date: date,
            startTime: entry.startTime,
            endTime: entry.endTime,
            subject: subjectMap[entry.subjectId]!,
            teacher: teacherMap[entry.teacherId],
            timetableId: entry.id,
            modality: entry.modality,
            timetableEntry: entry,
            classCount: entry.classCount,
            groupId: entry.groupId,
          ),
        );
      }
    }

    for (final exception in exceptions) {
      if (exception.status == ExceptionStatus.added &&
          exception.subjectId != null &&
          subjectMap.containsKey(exception.subjectId)) {
        // Check if a record exists, first by ID, then by fallback details for malformed records.
        bool alreadyRecorded = relevantRecords.any(
          (record) =>
              (record.scheduleExceptionId != null &&
                  record.scheduleExceptionId == exception.id) ||
              (record.scheduleExceptionId == null &&
                  record.subjectId == exception.subjectId &&
                  record.startTime == exception.startTime),
        );

        if (alreadyRecorded) continue;

        schedule.add(
          ScheduledClassView(
            date: date,
            startTime: exception.startTime!,
            endTime: exception.endTime!,
            subject: subjectMap[exception.subjectId]!,
            teacher: teacherMap[exception.teacherId],
            exceptionId: exception.id,
            modality: exception.modality,
          ),
        );
      }
    }

    return schedule;
  }

  Future<void> addTimetableEntry(TimetableEntry entry) async {
    if (_dbHelper == null) return;
    await _dbHelper.insertTimetableEntry(entry);
    await loadInitialSchedule();
  }

  // Update multiple entries connected by a group ID
  Future<void> updateGroupedTimetableEntries(
    String groupId,
    TimetableEntry templateEntry,
    Set<int> selectedDays,
  ) async {
    if (_dbHelper == null) return;

    // 1. Fetch existing entries for this group
    final existingEntries = await _dbHelper.getTimetableEntriesByGroupId(
      groupId,
    );
    final existingDays = existingEntries.map((e) => e.dayOfWeek).toSet();

    // 2. Identify entries to DELETE (days in DB but not in selectedDays)
    final daysToDelete = existingDays.difference(selectedDays);
    for (final day in daysToDelete) {
      final entryToDelete = existingEntries.firstWhere(
        (e) => e.dayOfWeek == day,
      );
      if (entryToDelete.id != null) {
        await _dbHelper.deleteTimetableEntry(entryToDelete.id!);
      }
    }

    // 3. Identify entries to ADD (days in selectedDays but not in DB)
    final daysToAdd = selectedDays.difference(existingDays);
    for (final day in daysToAdd) {
      final newEntry = TimetableEntry(
        subjectId: templateEntry.subjectId,
        dayOfWeek: day,
        startTime: templateEntry.startTime,
        endTime: templateEntry.endTime,
        teacherId: templateEntry.teacherId,
        modality: templateEntry.modality,
        scheduleId: templateEntry.scheduleId,
        classCount: templateEntry.classCount,
        groupId: groupId,
      );
      await _dbHelper.insertTimetableEntry(newEntry);
    }

    // 4. Identify entries to UPDATE (days in both)
    final daysToUpdate = selectedDays.intersection(existingDays);
    for (final day in daysToUpdate) {
      final existingEntry = existingEntries.firstWhere(
        (e) => e.dayOfWeek == day,
      );
      final updatedEntry = TimetableEntry(
        id: existingEntry.id,
        subjectId: templateEntry.subjectId,
        dayOfWeek: day,
        startTime: templateEntry.startTime,
        endTime: templateEntry.endTime,
        teacherId: templateEntry.teacherId,
        modality: templateEntry.modality,
        scheduleId: templateEntry.scheduleId,
        classCount: templateEntry.classCount,
        groupId: groupId,
      );
      await _dbHelper.updateTimetableEntry(updatedEntry);
    }

    await loadInitialSchedule();
  }

  // Get sibling entries for a group ID
  Future<List<TimetableEntry>> getSiblingEntries(String groupId) async {
    if (_dbHelper == null) return [];
    return await _dbHelper.getTimetableEntriesByGroupId(groupId);
  }

  Future<void> updateTimetableEntry(TimetableEntry entry) async {
    if (_dbHelper == null) return;
    await _dbHelper.updateTimetableEntry(entry);
    await loadInitialSchedule();
  }

  Future<void> deleteTimetableEntry(int id) async {
    if (_dbHelper == null) return;
    await _dbHelper.deleteTimetableEntry(id);
    await loadInitialSchedule();
  }

  Future<void> addScheduleException(ScheduleException exception) async {
    if (_dbHelper == null) return;
    await _dbHelper.insertScheduleException(exception);
    await loadInitialSchedule();
  }

  Future<void> deleteScheduleException(int id) async {
    if (_dbHelper == null) return;
    await _dbHelper.deleteScheduleException(id);
    await loadInitialSchedule();
  }
}
