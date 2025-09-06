import 'package:attendance_manager_app/models/schedule_exception.dart';
import 'package:attendance_manager_app/models/scheduled_class_view.dart';
import 'package:attendance_manager_app/models/timetable_entry.dart';
import 'package:flutter/material.dart';

import '../db/database_helper.dart';

class PlannerProvider extends ChangeNotifier {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  List<ScheduledClassView> _upcomingClasses = [];
  List<TimetableEntry> _timetable = [];
  int _loadedDays = 0;
  bool _isLoading = false;

  List<ScheduledClassView> get upcomingClasses => _upcomingClasses;
  List<TimetableEntry> get timetable => _timetable;
  bool get isLoading => _isLoading;

  PlannerProvider() {
    loadInitialSchedule();
    fetchTimetable();
  }

  Future<void> fetchTimetable() async {
    _timetable = await _dbHelper.getAllTimetableEntries();
    notifyListeners();
  }

  Future<void> loadInitialSchedule() async {
    _loadedDays = 0;
    _upcomingClasses = [];
    await loadNextDays(3); // Load initial 3 days
  }

  Future<void> loadNextDays(int days) async {
    if (_isLoading) return;

    _isLoading = true;
    notifyListeners();

    for (int i = 0; i < days; i++) {
      final dateToLoad = DateTime.now().add(Duration(days: _loadedDays));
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

  Future<List<ScheduledClassView>> _getCombinedScheduleForDate(DateTime date) async {
    final db = DatabaseHelper.instance;

    // 1. Get all subjects and teachers for easy lookup
    final allSubjects = await db.getAllSubjects();
    final allTeachers = await db.getAllTeachers();
    final subjectMap = {for (var s in allSubjects) s.id: s};
    final teacherMap = {for (var t in allTeachers) t.id: t};

    // 2. Get recurring classes for the day of the week
    final recurringEntries = await db.getTimetableEntriesForDay(date.weekday);

    // 3. Get exceptions for this specific date
    final exceptions = await db.getScheduleExceptionsForDateRange(date, date);
    final cancelledIds = exceptions
        .where((e) => e.status == ExceptionStatus.cancelled)
        .map((e) => e.timetableId)
        .toSet();

    final schedule = <ScheduledClassView>[];

    // 4. Process recurring entries, skipping cancelled ones
    for (final entry in recurringEntries) {
      if (cancelledIds.contains(entry.id)) continue;

      if (subjectMap.containsKey(entry.subjectId)) {
        schedule.add(ScheduledClassView(
          date: date,
          startTime: entry.startTime,
          endTime: entry.endTime,
          subject: subjectMap[entry.subjectId]!,
          teacher: teacherMap[entry.teacherId],
          timetableId: entry.id,
          modality: entry.modality,
          timetableEntry: entry,
        ));
      }
    }

    // 5. Process added one-off entries
    for (final exception in exceptions) {
      if (exception.status == ExceptionStatus.added &&
          exception.subjectId != null &&
          subjectMap.containsKey(exception.subjectId)) {
        schedule.add(ScheduledClassView(
          date: date,
          startTime: exception.startTime!,
          endTime: exception.endTime!,
          subject: subjectMap[exception.subjectId]!,
          teacher: teacherMap[exception.teacherId],
          exceptionId: exception.id,
          modality: exception.modality,
        ));
      }
    }

    return schedule;
  }

  Future<void> addTimetableEntry(TimetableEntry entry) async {
    await _dbHelper.insertTimetableEntry(entry);
    await fetchTimetable();
    await loadInitialSchedule(); // Refresh schedule
  }

  Future<void> updateTimetableEntry(TimetableEntry entry) async {
    await _dbHelper.updateTimetableEntry(entry);
    await fetchTimetable();
    await loadInitialSchedule();
  }

  Future<void> deleteTimetableEntry(int id) async {
    await _dbHelper.deleteTimetableEntry(id);
    await fetchTimetable();
    await loadInitialSchedule();
  }

  Future<void> addScheduleException(ScheduleException exception) async {
    await _dbHelper.insertScheduleException(exception);
    await loadInitialSchedule(); // Refresh schedule
  }

  Future<void> deleteScheduleException(int id) async {
    await _dbHelper.deleteScheduleException(id);
    await loadInitialSchedule();
  }
}
