import 'package:attendance_manager_app/models/schedule_exception.dart';
import 'package:attendance_manager_app/models/timetable_entry.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/attendance_record.dart';
import '../models/department.dart';
import '../models/subject.dart';
import '../models/teacher.dart';

class DatabaseHelper {
  static const _databaseName = "Attendance.db";
  static const _databaseVersion = 6; // Incremented version

  static const tableSubjects = 'subjects';
  static const tableRecords = 'records';
  static const tableDepartments = 'departments';
  static const tableTeachers = 'teachers';
  static const tableTimetable = 'timetable';
  static const tableScheduleExceptions = 'schedule_exceptions';

  DatabaseHelper._privateConstructor();
  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();

  static Database? _database;
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  _initDatabase() async {
    if (kIsWeb) {
      return await openDatabase(_databaseName,
          version: _databaseVersion, onCreate: _onCreate, onUpgrade: _onUpgrade);
    }
    String path = join(await getDatabasesPath(), _databaseName);
    return await openDatabase(path,
        version: _databaseVersion, onCreate: _onCreate, onUpgrade: _onUpgrade);
  }

  Future _onCreate(Database db, int version) async {
     await db.execute('''
          CREATE TABLE $tableDepartments (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL UNIQUE
          )
          ''');
    await db.execute('''
          CREATE TABLE $tableSubjects (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            departmentId INTEGER NOT NULL,
            attendedClasses INTEGER NOT NULL,
            totalClasses INTEGER NOT NULL,
            requiredPercentage INTEGER NOT NULL,
            FOREIGN KEY (departmentId) REFERENCES $tableDepartments (id) ON DELETE CASCADE
          )
          ''');
    await db.execute('''
          CREATE TABLE $tableTeachers (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            departmentId INTEGER NOT NULL,
            imagePath TEXT,
            FOREIGN KEY (departmentId) REFERENCES $tableDepartments (id) ON DELETE CASCADE
          )
          ''');
    await db.execute('''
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
    await _createPlannerTables(db);
  }

  Future<void> _createPlannerTables(Database db) async {
    await db.execute('''
          CREATE TABLE $tableTimetable (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            subjectId INTEGER NOT NULL,
            dayOfWeek INTEGER NOT NULL,
            startTime TEXT NOT NULL,
            endTime TEXT NOT NULL,
            teacherId INTEGER,
            modality TEXT,
            FOREIGN KEY (subjectId) REFERENCES $tableSubjects (id) ON DELETE CASCADE,
            FOREIGN KEY (teacherId) REFERENCES $tableTeachers (id) ON DELETE SET NULL
          )
          ''');
    await db.execute('''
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
            FOREIGN KEY (timetableId) REFERENCES $tableTimetable (id) ON DELETE CASCADE,
            FOREIGN KEY (subjectId) REFERENCES $tableSubjects (id) ON DELETE CASCADE,
            FOREIGN KEY (teacherId) REFERENCES $tableTeachers (id) ON DELETE SET NULL
          )
          ''');
  }

  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE $tableRecords ADD COLUMN remark TEXT;');
      await db.execute('ALTER TABLE $tableRecords ADD COLUMN teacherId INTEGER;');
      await db.execute('ALTER TABLE $tableRecords ADD COLUMN modality TEXT;');
       await db.execute('''
          CREATE TABLE $tableDepartments (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL UNIQUE
          )
          ''');
      await db.execute('''
          CREATE TABLE $tableTeachers (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            departmentId INTEGER NOT NULL,
            imagePath TEXT,
            FOREIGN KEY (departmentId) REFERENCES $tableDepartments (id) ON DELETE CASCADE
          )
          ''');
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE $tableRecords ADD COLUMN classCount INTEGER NOT NULL DEFAULT 1;');
    }
    if (oldVersion < 4) {
      await _createPlannerTables(db);
    }
    if (oldVersion < 5) {
        await db.execute('ALTER TABLE $tableSubjects ADD COLUMN departmentId INTEGER REFERENCES $tableDepartments(id)');
        await db.execute('DROP TABLE IF EXISTS $tableTimetable');
        await db.execute('DROP TABLE IF EXISTS $tableScheduleExceptions');
        await _createPlannerTables(db);
    }
    if (oldVersion < 6) {
        await db.execute('ALTER TABLE $tableTimetable ADD COLUMN modality TEXT');
        await db.execute('ALTER TABLE $tableScheduleExceptions ADD COLUMN modality TEXT');
    }
  }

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

  Future<int> updateSubject(Subject subject) async {
    Database db = await instance.database;
    return await db.update(tableSubjects, subject.toMap(), where: 'id = ?', whereArgs: [subject.id]);
  }

  // Record CRUD
  Future<int> insertRecord(AttendanceRecord record) async {
    Database db = await instance.database;
    return await db.insert(tableRecords, record.toMap());
  }

  Future<int> updateRecord(AttendanceRecord record) async {
    Database db = await instance.database;
    return await db.update(tableRecords, record.toMap(), where: 'id = ?', whereArgs: [record.id]);
  }

  Future<List<AttendanceRecord>> getRecordsForSubject(int subjectId) async {
    Database db = await instance.database;
    final res = await db.query(tableRecords, where: 'subjectId = ?', whereArgs: [subjectId], orderBy: 'timestamp DESC');
    return res.isNotEmpty ? res.map((c) => AttendanceRecord.fromMap(c)).toList() : [];
  }

  Future<List<AttendanceRecord>> getRecordsForDate(DateTime date) async {
    Database db = await instance.database;
    final startOfDay = DateTime(date.year, date.month, date.day).toIso8601String();
    final endOfDay = DateTime(date.year, date.month, date.day, 23, 59, 59).toIso8601String();
    final res = await db.query(tableRecords,
        where: 'timestamp BETWEEN ? AND ?', whereArgs: [startOfDay, endOfDay], orderBy: 'timestamp ASC');
    return res.isNotEmpty ? res.map((c) => AttendanceRecord.fromMap(c)).toList() : [];
  }

  Future<int> deleteRecord(int id) async {
    Database db = await instance.database;
    return await db.delete(tableRecords, where: 'id = ?', whereArgs: [id]);
  }

  // Department CRUD
  Future<int> insertDepartment(Department department) async {
    Database db = await instance.database;
    return await db.insert(tableDepartments, department.toMap(), conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<List<Department>> getAllDepartments() async {
    Database db = await instance.database;
    final res = await db.query(tableDepartments, orderBy: 'name ASC');
    return res.isNotEmpty ? res.map((c) => Department.fromMap(c)).toList() : [];
  }

  Future<int> updateDepartment(Department department) async {
    Database db = await instance.database;
    return await db.update(tableDepartments, department.toMap(), where: 'id = ?', whereArgs: [department.id]);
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

  Future<int> updateTeacher(Teacher teacher) async {
    Database db = await instance.database;
    return await db.update(tableTeachers, teacher.toMap(), where: 'id = ?', whereArgs: [teacher.id]);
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
    return await db.update(tableTimetable, entry.toMap(), where: 'id = ?', whereArgs: [entry.id]);
  }

  Future<int> deleteTimetableEntry(int id) async {
    Database db = await instance.database;
    return await db.delete(tableTimetable, where: 'id = ?', whereArgs: [id]);
  }

  Future<List<TimetableEntry>> getTimetableEntriesForDay(int dayOfWeek) async {
    Database db = await instance.database;
    final res = await db.query(tableTimetable, where: 'dayOfWeek = ?', whereArgs: [dayOfWeek], orderBy: 'startTime ASC');
    return res.isNotEmpty ? res.map((e) => TimetableEntry.fromMap(e)).toList() : [];
  }

  Future<List<TimetableEntry>> getAllTimetableEntries() async {
    Database db = await instance.database;
    final res = await db.query(tableTimetable, orderBy: 'dayOfWeek, startTime ASC');
    return res.isNotEmpty ? res.map((e) => TimetableEntry.fromMap(e)).toList() : [];
  }

  // Exception CRUD
  Future<int> insertScheduleException(ScheduleException exception) async {
    Database db = await instance.database;
    return await db.insert(tableScheduleExceptions, exception.toMap());
  }

  Future<int> deleteScheduleException(int id) async {
    Database db = await instance.database;
    return await db.delete(tableScheduleExceptions, where: 'id = ?', whereArgs: [id]);
  }

  Future<List<ScheduleException>> getScheduleExceptionsForDateRange(DateTime start, DateTime end) async {
    Database db = await instance.database;
    final res = await db.query(tableScheduleExceptions, where: 'date BETWEEN ? AND ?', whereArgs: [
      start.toIso8601String().substring(0, 10),
      end.toIso8601String().substring(0, 10)
    ]);
    return res.isNotEmpty ? res.map((e) => ScheduleException.fromMap(e)).toList() : [];
  }

  // Backup/Restore helpers
  Future<void> clearAllData() async {
    Database db = await instance.database;
    await db.delete(tableRecords);
    await db.delete(tableSubjects);
    await db.delete(tableTeachers);
    await db.delete(tableDepartments);
    await db.delete(tableTimetable);
    await db.delete(tableScheduleExceptions);
  }

  Future<List<Map<String, dynamic>>> getAllRecordsAsMaps() async {
    Database db = await instance.database;
    return await db.query(tableRecords);
  }
}
