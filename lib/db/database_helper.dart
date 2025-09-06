import 'package:attendance_manager_app/models/schedule.dart';
import 'package:attendance_manager_app/models/schedule_exception.dart';
import 'package:attendance_manager_app/models/timetable_entry.dart';
import 'package:attendance_manager_app/services/cloud_schedule_service.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/attendance_record.dart';
import '../models/department.dart';
import '../models/subject.dart';
import '../models/teacher.dart';

class DatabaseHelper {
  static const _databaseName = "Attendance.db";
  // Incremented version to add `isEditable` column.
  static const _databaseVersion = 11;

  // Table names
  static const tableSubjects = 'subjects';
  static const tableRecords = 'records';
  static const tableDepartments = 'departments';
  static const tableTeachers = 'teachers';
  static const tableTimetable = 'timetable';
  static const tableScheduleExceptions = 'schedule_exceptions';
  static const tableSchedules = 'schedules';
  static const tableModalitySuggestions = 'modality_suggestions';

  // --- Singleton Pattern ---
  DatabaseHelper._privateConstructor();
  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();

  static Database? _database;
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final path =
        kIsWeb ? _databaseName : join(await getDatabasesPath(), _databaseName);

    return await openDatabase(
      path,
      version: _databaseVersion,
      onConfigure: _onConfigure,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  // --- Database Creation and Migration ---

  // Enable foreign key support in SQLite
  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  // Called when the database is created for the first time.
  Future<void> _onCreate(Database db, int version) async {
    await _createAllTables(db);
  }

  // Handles database schema upgrades.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 11) {
        // For users coming from version < 11, we drop and recreate for simplicity.
        // In a real production app with user data, an ALTER TABLE statement would be required.
        await _dropAllTables(db);
        await _createAllTables(db);
    } else {
      // Future migration logic would go here
    }
  }

  Future<void> _dropAllTables(Database db) async {
    final batch = db.batch();
    // Drop tables in reverse order of dependency to avoid foreign key constraint errors
    batch.execute('DROP TABLE IF EXISTS $tableRecords');
    batch.execute('DROP TABLE IF EXISTS $tableScheduleExceptions');
    batch.execute('DROP TABLE IF EXISTS $tableTimetable');
    batch.execute('DROP TABLE IF EXISTS $tableSubjects');
    batch.execute('DROP TABLE IF EXISTS $tableTeachers');
    batch.execute('DROP TABLE IF EXISTS $tableDepartments');
    batch.execute('DROP TABLE IF EXISTS $tableSchedules');
    batch.execute('DROP TABLE IF EXISTS $tableModalitySuggestions');
    await batch.commit(noResult: true);
  }

  Future<void> _createAllTables(Database db) async {
    final batch = db.batch();

    // --- CREATE TABLES ---
    batch.execute('''
      CREATE TABLE $tableDepartments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE
      )
    ''');

    batch.execute('''
      CREATE TABLE $tableSchedules (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        isEditable INTEGER NOT NULL DEFAULT 1
      )
    ''');

    batch.execute('''
      CREATE TABLE $tableTeachers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        departmentId INTEGER NOT NULL,
        imagePath TEXT,
        designation TEXT,
        remarks TEXT,
        UNIQUE (name, departmentId),
        FOREIGN KEY (departmentId) REFERENCES $tableDepartments (id) ON DELETE CASCADE
      )
    ''');

    batch.execute('''
      CREATE TABLE $tableSubjects (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        departmentId INTEGER NOT NULL,
        attendedClasses INTEGER NOT NULL DEFAULT 0,
        totalClasses INTEGER NOT NULL DEFAULT 0,
        requiredPercentage INTEGER NOT NULL DEFAULT 75,
        UNIQUE (name, departmentId),
        FOREIGN KEY (departmentId) REFERENCES $tableDepartments (id) ON DELETE CASCADE
      )
    ''');

    batch.execute('''
      CREATE TABLE $tableRecords (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        subjectId INTEGER NOT NULL,
        timestamp TEXT NOT NULL,
        status TEXT NOT NULL,
        remark TEXT,
        teacherId INTEGER,
        modality TEXT,
        classCount INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY (subjectId) REFERENCES $tableSubjects (id) ON DELETE CASCADE,
        FOREIGN KEY (teacherId) REFERENCES $tableTeachers (id) ON DELETE SET NULL
      )
    ''');

    batch.execute('''
      CREATE TABLE $tableTimetable (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        subjectId INTEGER NOT NULL,
        dayOfWeek INTEGER NOT NULL CHECK(dayOfWeek >= 1 AND dayOfWeek <= 7),
        startTime TEXT NOT NULL,
        endTime TEXT NOT NULL,
        teacherId INTEGER,
        modality TEXT,
        scheduleId INTEGER NOT NULL,
        FOREIGN KEY (subjectId) REFERENCES $tableSubjects (id) ON DELETE CASCADE,
        FOREIGN KEY (teacherId) REFERENCES $tableTeachers (id) ON DELETE SET NULL,
        FOREIGN KEY (scheduleId) REFERENCES $tableSchedules (id) ON DELETE CASCADE
      )
    ''');

    batch.execute('''
      CREATE TABLE $tableScheduleExceptions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        status TEXT NOT NULL,
        timetableId INTEGER,
        subjectId INTEGER,
        startTime TEXT,
        endTime TEXT,
        teacherId INTEGER,
        modality TEXT,
        scheduleId INTEGER NOT NULL,
        FOREIGN KEY (timetableId) REFERENCES $tableTimetable (id) ON DELETE CASCADE,
        FOREIGN KEY (subjectId) REFERENCES $tableSubjects (id) ON DELETE CASCADE,
        FOREIGN KEY (teacherId) REFERENCES $tableTeachers (id) ON DELETE SET NULL,
        FOREIGN KEY (scheduleId) REFERENCES $tableSchedules (id) ON DELETE CASCADE
      )
    ''');

    batch.execute('''
      CREATE TABLE $tableModalitySuggestions (name TEXT PRIMARY KEY)
    ''');

    // --- CREATE INDEXES for performance ---
    batch.execute('CREATE INDEX idx_teachers_departmentId ON $tableTeachers(departmentId)');
    batch.execute('CREATE INDEX idx_subjects_departmentId ON $tableSubjects(departmentId)');
    batch.execute('CREATE INDEX idx_records_subjectId ON $tableRecords(subjectId)');
    batch.execute('CREATE INDEX idx_timetable_subjectId ON $tableTimetable(subjectId)');
    batch.execute('CREATE INDEX idx_timetable_scheduleId ON $tableTimetable(scheduleId)');
    batch.execute('CREATE INDEX idx_schedule_exceptions_scheduleId ON $tableScheduleExceptions(scheduleId)');

    // --- Seed initial data ---
    // Insert a non-editable default schedule
    batch.insert(tableSchedules, {'name': 'Default Schedule', 'isEditable': 0});

    await batch.commit(noResult: true);
  }

  // --- Schedule Helpers ---

  Future<int> _findOrCreateDepartment(Transaction txn, String name) async {
    var result = await txn.query(tableDepartments, columns: ['id'], where: 'name = ?', whereArgs: [name]);
    if (result.isNotEmpty) {
      return result.first['id'] as int;
    }
    return await txn.insert(tableDepartments, {'name': name}, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<int> _findOrCreateSubject(Transaction txn, String name, int departmentId) async {
    var result = await txn.query(tableSubjects, columns: ['id'], where: 'name = ? AND departmentId = ?', whereArgs: [name, departmentId]);
     if (result.isNotEmpty) {
      return result.first['id'] as int;
    }
    return await txn.insert(tableSubjects, {'name': name, 'departmentId': departmentId, 'attendedClasses': 0, 'totalClasses': 0, 'requiredPercentage': 75}, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<void> copyCloudSchedule(CloudScheduleTemplate template) async {
    final db = await instance.database;

    await db.transaction((txn) async {
      // 1. Create the new schedule
      final newScheduleId = await txn.insert(tableSchedules, {'name': '${template.schedule.name} (copy)'});

      // 2. Loop through template entries and create them
      for (final entryTemplate in template.entries) {
        // Find or create department and subject
        final deptId = await _findOrCreateDepartment(txn, entryTemplate.departmentName);
        final subjectId = await _findOrCreateSubject(txn, entryTemplate.subjectName, deptId);

        // Create the timetable entry
        final newEntry = TimetableEntry(
          subjectId: subjectId,
          dayOfWeek: entryTemplate.dayOfWeek,
          startTime: entryTemplate.startTime,
          endTime: entryTemplate.endTime,
          scheduleId: newScheduleId,
        );
        await txn.insert(tableTimetable, newEntry.toMap());
      }
    });
  }

  // --- CRUD Operations ---

  // Subject CRUD
  Future<int> insertSubject(Subject subject) async {
    Database db = await instance.database;
    return await db.insert(tableSubjects, subject.toMap());
  }

  Future<List<Subject>> getAllSubjects() async {
    Database db = await instance.database;
    final res = await db.query(tableSubjects, orderBy: 'name ASC');
    return res.isNotEmpty ? res.map((c) => Subject.fromMap(c)).toList() : [];
  }

  Future<List<Subject>> getSubjectsForDepartment(int departmentId) async {
    Database db = await instance.database;
    final res = await db.query(tableSubjects,
        where: 'departmentId = ?', whereArgs: [departmentId], orderBy: 'name ASC');
    return res.isNotEmpty ? res.map((c) => Subject.fromMap(c)).toList() : [];
  }

  Future<int> updateSubject(Subject subject) async {
    Database db = await instance.database;
    return await db.update(tableSubjects, subject.toMap(),
        where: 'id = ?', whereArgs: [subject.id]);
  }

  Future<int> deleteSubject(int id) async {
    Database db = await instance.database;
    return await db.delete(tableSubjects, where: 'id = ?', whereArgs: [id]);
  }

  // Record CRUD
  Future<int> insertRecord(AttendanceRecord record) async {
    Database db = await instance.database;
    return await db.insert(tableRecords, record.toMap());
  }

  Future<int> updateRecord(AttendanceRecord record) async {
    Database db = await instance.database;
    return await db.update(tableRecords, record.toMap(),
        where: 'id = ?', whereArgs: [record.id]);
  }

  Future<List<AttendanceRecord>> getRecordsForSubject(int subjectId) async {
    Database db = await instance.database;
    final res = await db.query(tableRecords,
        where: 'subjectId = ?', whereArgs: [subjectId], orderBy: 'timestamp DESC');
    return res.isNotEmpty
        ? res.map((c) => AttendanceRecord.fromMap(c)).toList()
        : [];
  }

  Future<List<AttendanceRecord>> getRecordsForDate(DateTime date) async {
    Database db = await instance.database;
    final startOfDay =
        DateTime(date.year, date.month, date.day).toIso8601String();
    final endOfDay = DateTime(date.year, date.month, date.day, 23, 59, 59)
        .toIso8601String();
    final res = await db.query(tableRecords,
        where: 'timestamp BETWEEN ? AND ?',
        whereArgs: [startOfDay, endOfDay],
        orderBy: 'timestamp ASC');
    return res.isNotEmpty
        ? res.map((c) => AttendanceRecord.fromMap(c)).toList()
        : [];
  }

  Future<int> deleteRecord(int id) async {
    Database db = await instance.database;
    return await db.delete(tableRecords, where: 'id = ?', whereArgs: [id]);
  }

  // Department CRUD
  Future<int> insertDepartment(Department department) async {
    Database db = await instance.database;
    return await db.insert(tableDepartments, department.toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<List<Department>> getAllDepartments() async {
    Database db = await instance.database;
    final res = await db.query(tableDepartments, orderBy: 'name ASC');
    return res.isNotEmpty ? res.map((c) => Department.fromMap(c)).toList() : [];
  }

  Future<int> updateDepartment(Department department) async {
    Database db = await instance.database;
    return await db.update(tableDepartments, department.toMap(),
        where: 'id = ?', whereArgs: [department.id]);
  }

  Future<int> deleteDepartment(int id) async {
    Database db = await instance.database;
    return await db.delete(tableDepartments, where: 'id = ?', whereArgs: [id]);
  }

  // Teacher CRUD
  Future<int> insertTeacher(Teacher teacher) async {
    Database db = await instance.database;
    return await db.insert(tableTeachers, teacher.toMap());
  }

  Future<List<Teacher>> getAllTeachers() async {
    Database db = await instance.database;
    final res = await db.query(tableTeachers, orderBy: 'name ASC');
    return res.isNotEmpty ? res.map((c) => Teacher.fromMap(c)).toList() : [];
  }

  Future<List<Teacher>> getTeachersForDepartment(int departmentId) async {
    Database db = await instance.database;
    final res = await db.query(tableTeachers,
        where: 'departmentId = ?', whereArgs: [departmentId], orderBy: 'name ASC');
    return res.isNotEmpty ? res.map((c) => Teacher.fromMap(c)).toList() : [];
  }

  Future<int> updateTeacher(Teacher teacher) async {
    Database db = await instance.database;
    return await db.update(tableTeachers, teacher.toMap(),
        where: 'id = ?', whereArgs: [teacher.id]);
  }

  Future<int> deleteTeacher(int id) async {
    Database db = await instance.database;
    return await db.delete(tableTeachers, where: 'id = ?', whereArgs: [id]);
  }

  // Timetable CRUD
  Future<int> insertTimetableEntry(TimetableEntry entry) async {
    Database db = await instance.database;
    return await db.insert(tableTimetable, entry.toMap());
  }

  Future<int> updateTimetableEntry(TimetableEntry entry) async {
    Database db = await instance.database;
    return await db.update(tableTimetable, entry.toMap(),
        where: 'id = ?', whereArgs: [entry.id]);
  }

  Future<int> deleteTimetableEntry(int id) async {
    Database db = await instance.database;
    return await db.delete(tableTimetable, where: 'id = ?', whereArgs: [id]);
  }

  Future<List<TimetableEntry>> getTimetableEntriesForDay(
      int dayOfWeek, int scheduleId) async {
    Database db = await instance.database;
    final res = await db.query(tableTimetable,
        where: 'dayOfWeek = ? AND scheduleId = ?',
        whereArgs: [dayOfWeek, scheduleId],
        orderBy: 'startTime ASC');
    return res.isNotEmpty
        ? res.map((e) => TimetableEntry.fromMap(e)).toList()
        : [];
  }

  Future<List<TimetableEntry>> getAllTimetableEntries(int scheduleId) async {
    Database db = await instance.database;
    final res = await db.query(tableTimetable,
        where: 'scheduleId = ?',
        whereArgs: [scheduleId],
        orderBy: 'dayOfWeek, startTime ASC');
    return res.isNotEmpty
        ? res.map((e) => TimetableEntry.fromMap(e)).toList()
        : [];
  }

  // Exception CRUD
  Future<int> insertScheduleException(ScheduleException exception) async {
    Database db = await instance.database;
    return await db.insert(tableScheduleExceptions, exception.toMap());
  }

  Future<int> deleteScheduleException(int id) async {
    Database db = await instance.database;
    return await db.delete(tableScheduleExceptions,
        where: 'id = ?', whereArgs: [id]);
  }

  Future<List<ScheduleException>> getScheduleExceptionsForDateRange(
      DateTime start, DateTime end, int scheduleId) async {
    Database db = await instance.database;
    final res = await db.query(tableScheduleExceptions,
        where: 'date BETWEEN ? AND ? AND scheduleId = ?',
        whereArgs: [
          start.toIso8601String().substring(0, 10),
          end.toIso8601String().substring(0, 10),
          scheduleId
        ]);
    return res.isNotEmpty
        ? res.map((e) => ScheduleException.fromMap(e)).toList()
        : [];
  }

  // Schedule CRUD
  Future<int> insertSchedule(Schedule schedule) async {
    Database db = await instance.database;
    return await db.insert(tableSchedules, schedule.toMap());
  }

  Future<List<Schedule>> getAllSchedules() async {
    Database db = await instance.database;
    final res = await db.query(tableSchedules, orderBy: 'name ASC');
    return res.isNotEmpty ? res.map((s) => Schedule.fromMap(s)).toList() : [];
  }

  Future<int> updateSchedule(Schedule schedule) async {
    Database db = await instance.database;
    return await db.update(tableSchedules, schedule.toMap(),
        where: 'id = ?', whereArgs: [schedule.id]);
  }

  Future<int> deleteSchedule(int id) async {
    Database db = await instance.database;
    return await db.delete(tableSchedules, where: 'id = ?', whereArgs: [id]);
  }

  // Modality Suggestions CRUD
  Future<int> insertModalitySuggestion(String name) async {
    Database db = await instance.database;
    return await db.insert(tableModalitySuggestions, {'name': name},
        conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<List<String>> getAllModalitySuggestions() async {
    Database db = await instance.database;
    final res = await db.query(tableModalitySuggestions, orderBy: 'name ASC');
    return res.isNotEmpty ? res.map((m) => m['name'] as String).toList() : [];
  }

  Future<int> deleteModalitySuggestion(String name) async {
    Database db = await instance.database;
    return await db
        .delete(tableModalitySuggestions, where: 'name = ?', whereArgs: [name]);
  }

  // --- Backup/Restore and Utility ---
  Future<void> clearAllData() async {
    Database db = await instance.database;
    await _dropAllTables(db);
    await _createAllTables(db);
  }

  Future<List<Map<String, dynamic>>> getAllRecordsAsMaps() async {
    Database db = await instance.database;
    return await db.query(tableRecords);
  }
}
