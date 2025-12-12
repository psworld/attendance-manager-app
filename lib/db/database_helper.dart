import 'dart:async';

import 'package:attendance_manager_app/models/department.dart';
import 'package:attendance_manager_app/models/schedule.dart';
import 'package:attendance_manager_app/models/schedule_exception.dart';
import 'package:attendance_manager_app/models/teacher.dart';
import 'package:attendance_manager_app/models/subject.dart';
import 'package:attendance_manager_app/models/timetable_entry.dart';
import 'package:attendance_manager_app/services/cloud_schedule_service.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:attendance_manager_app/models/attendance_record.dart';

class DatabaseHelper {
  static const _databaseVersion = 17;

  // Table names
  static const tableSubjects = 'subjects';
  static const tableRecords = 'records';
  static const tableDepartments = 'departments';
  static const tableTeachers = 'teachers';
  static const tableTimetable = 'timetable';
  static const tableScheduleExceptions = 'schedule_exceptions';
  static const tableSchedules = 'schedules';
  static const tableModalitySuggestions = 'modality_suggestions';

  Database? _database;
  final String? userId;

  // The constructor is now public and requires a userId
  DatabaseHelper({required this.userId});

  String get _databaseName => 'user_data_$userId.db';

  Future<Database> get database async {
    // If userId is null, we are logged out, so we throw an error.
    if (userId == null) {
      throw Exception('User is not logged in. Cannot access database.');
    }
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }

  Future<Database> _initDatabase() async {
    final path = kIsWeb
        ? _databaseName
        : join(await getDatabasesPath(), _databaseName);

    return await openDatabase(
      path,
      version: _databaseVersion,
      onConfigure: _onConfigure,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _onCreate(Database db, int version) async {
    await _createAllTables(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // This is a destructive migration. For a production app, you would use ALTER TABLE statements.
    if (oldVersion < 13) {
      await _dropAllTables(db);
      await _createAllTables(db);
    }
    if (oldVersion < 14) {
      await db.execute(
        'ALTER TABLE $tableSubjects ADD COLUMN canceledClasses INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute(
        'ALTER TABLE $tableSubjects ADD COLUMN includeCancelledInCalculation INTEGER NOT NULL DEFAULT 0',
      );
    }
    if (oldVersion < 15) {
      await db.execute(
        'ALTER TABLE $tableTimetable ADD COLUMN classCount INTEGER NOT NULL DEFAULT 1',
      );
    }
    if (oldVersion < 16) {
      await db.execute('ALTER TABLE $tableTimetable ADD COLUMN groupId TEXT');
    }
    if (oldVersion < 17) {
      // Check if column exists before adding to avoid error if it was already added via _onCreate in a previous run
      // However, ALTER TABLE ADD COLUMN usually throws if exists. We'll wrap in try-catch or just execute.
      // Since we want to be safe, we can catch the specific error or just let it run knowing checking columns in sqflite inside onUpgrade is tricky without helpers.
      // A simple way is to ignore the error if it says "duplicate column".
      try {
        await db.execute('ALTER TABLE $tableRecords ADD COLUMN objective TEXT');
      } catch (e) {
        // Ignore "duplicate column" error
        debugPrint('Error adding objective column: $e');
      }
    }
  }

  Future<void> _dropAllTables(DatabaseExecutor db) async {
    final batch = db.batch();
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

  Future<void> _createAllTables(DatabaseExecutor db) async {
    final batch = db.batch();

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
        canceledClasses INTEGER NOT NULL DEFAULT 0,
        includeCancelledInCalculation INTEGER NOT NULL DEFAULT 0,
        requiredPercentage INTEGER NOT NULL DEFAULT 75,
        UNIQUE (name, departmentId),
        FOREIGN KEY (departmentId) REFERENCES $tableDepartments (id) ON DELETE CASCADE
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
        classCount INTEGER NOT NULL DEFAULT 1,
        groupId TEXT,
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
      CREATE TABLE $tableRecords (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        subjectId INTEGER NOT NULL,
        timestamp TEXT NOT NULL,
        status TEXT NOT NULL,
        remark TEXT,
        teacherId INTEGER,
        modality TEXT,
        classCount INTEGER NOT NULL DEFAULT 1,
        objective TEXT,
        startTime TEXT,
        endTime TEXT,
        timetableEntryId INTEGER,
        scheduleExceptionId INTEGER,
        FOREIGN KEY (subjectId) REFERENCES $tableSubjects (id) ON DELETE CASCADE,
        FOREIGN KEY (teacherId) REFERENCES $tableTeachers (id) ON DELETE SET NULL,
        FOREIGN KEY (timetableEntryId) REFERENCES $tableTimetable (id) ON DELETE SET NULL,
        FOREIGN KEY (scheduleExceptionId) REFERENCES $tableScheduleExceptions (id) ON DELETE SET NULL
      )
    ''');

    batch.execute('''
      CREATE TABLE $tableModalitySuggestions (name TEXT PRIMARY KEY)
    ''');

    batch.execute(
      'CREATE INDEX idx_teachers_departmentId ON $tableTeachers(departmentId)',
    );
    batch.execute(
      'CREATE INDEX idx_subjects_departmentId ON $tableSubjects(departmentId)',
    );
    batch.execute(
      'CREATE INDEX idx_records_subjectId ON $tableRecords(subjectId)',
    );
    batch.execute(
      'CREATE INDEX idx_records_timestamp ON $tableRecords(timestamp)',
    );
    batch.execute(
      'CREATE INDEX idx_timetable_subjectId ON $tableTimetable(subjectId)',
    );
    batch.execute(
      'CREATE INDEX idx_timetable_scheduleId ON $tableTimetable(scheduleId)',
    );
    batch.execute(
      'CREATE INDEX idx_schedule_exceptions_scheduleId ON $tableScheduleExceptions(scheduleId)',
    );

    batch.insert(tableSchedules, {'name': 'Default Schedule', 'isEditable': 0});

    await batch.commit(noResult: true);
  }

  Future<int> _findOrCreateDepartment(Transaction txn, String name) async {
    var result = await txn.query(
      tableDepartments,
      columns: ['id'],
      where: 'name = ?',
      whereArgs: [name],
    );
    if (result.isNotEmpty) {
      return result.first['id'] as int;
    }
    return await txn.insert(tableDepartments, {
      'name': name,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<int> _findOrCreateSubject(
    Transaction txn,
    String name,
    int departmentId,
  ) async {
    var result = await txn.query(
      tableSubjects,
      columns: ['id'],
      where: 'name = ? AND departmentId = ?',
      whereArgs: [name, departmentId],
    );
    if (result.isNotEmpty) {
      return result.first['id'] as int;
    }
    return await txn.insert(tableSubjects, {
      'name': name,
      'departmentId': departmentId,
      'attendedClasses': 0,
      'totalClasses': 0,
      'canceledClasses': 0,
      'includeCancelledInCalculation': 0,
      'requiredPercentage': 75,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<void> copyCloudSchedule(CloudScheduleTemplate template) async {
    final db = await database;

    await db.transaction((txn) async {
      final newScheduleId = await txn.insert(tableSchedules, {
        'name': '${template.schedule.name} (copy)',
      });

      for (final entryTemplate in template.entries) {
        final deptId = await _findOrCreateDepartment(
          txn,
          entryTemplate.departmentName,
        );
        final subjectId = await _findOrCreateSubject(
          txn,
          entryTemplate.subjectName,
          deptId,
        );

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

  Future<int> insertRecord(AttendanceRecord record) async {
    Database db = await database;
    return await db.insert(tableRecords, record.toMap());
  }

  Future<int> updateRecord(AttendanceRecord record) async {
    Database db = await database;
    return await db.update(
      tableRecords,
      record.toMap(),
      where: 'id = ?',
      whereArgs: [record.id],
    );
  }

  Future<List<AttendanceRecord>> getRecordsForSubject(int subjectId) async {
    Database db = await database;
    final res = await db.query(
      tableRecords,
      where: 'subjectId = ?',
      whereArgs: [subjectId],
      orderBy: 'timestamp DESC',
    );
    return res.isNotEmpty
        ? res.map((c) => AttendanceRecord.fromMap(c)).toList()
        : [];
  }

  Future<List<AttendanceRecord>> getRecordsForDate(DateTime date) async {
    Database db = await database;
    final startOfDay = DateTime(
      date.year,
      date.month,
      date.day,
    ).toIso8601String();
    final endOfDay = DateTime(
      date.year,
      date.month,
      date.day,
      23,
      59,
      59,
    ).toIso8601String();
    final res = await db.query(
      tableRecords,
      where: 'timestamp BETWEEN ? AND ?',
      whereArgs: [startOfDay, endOfDay],
      orderBy: 'timestamp ASC',
    );
    return res.isNotEmpty
        ? res.map((c) => AttendanceRecord.fromMap(c)).toList()
        : [];
  }

  Future<List<AttendanceRecord>> getPaginatedFilteredRecords({
    int offset = 0,
    int limit = 15,
    DateTime? startDate,
    DateTime? endDate,
    int? subjectId,
    int? teacherId,
    AttendanceStatus? status,
  }) async {
    final db = await database;
    List<String> whereClauses = [];
    List<dynamic> whereArgs = [];

    if (startDate != null) {
      whereClauses.add('timestamp >= ?');
      whereArgs.add(
        DateTime(
          startDate.year,
          startDate.month,
          startDate.day,
        ).toIso8601String(),
      );
    }
    if (endDate != null) {
      whereClauses.add('timestamp <= ?');
      whereArgs.add(
        DateTime(
          endDate.year,
          endDate.month,
          endDate.day,
          23,
          59,
          59,
        ).toIso8601String(),
      );
    }
    if (subjectId != null) {
      whereClauses.add('subjectId = ?');
      whereArgs.add(subjectId);
    }
    if (teacherId != null) {
      whereClauses.add('teacherId = ?');
      whereArgs.add(teacherId);
    }
    if (status != null) {
      whereClauses.add('status = ?');
      whereArgs.add(status.name);
    }

    final whereString = whereClauses.isNotEmpty
        ? whereClauses.join(' AND ')
        : null;

    final recordsRes = await db.query(
      tableRecords,
      where: whereString,
      whereArgs: whereArgs,
      orderBy: 'timestamp DESC',
      limit: limit,
      offset: offset,
    );

    return recordsRes.map((map) => AttendanceRecord.fromMap(map)).toList();
  }

  Future<int> deleteRecord(int id) async {
    Database db = await database;
    return await db.delete(tableRecords, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> insertTimetableEntry(TimetableEntry entry) async {
    Database db = await database;
    return await db.insert(tableTimetable, entry.toMap());
  }

  Future<int> updateTimetableEntry(TimetableEntry entry) async {
    Database db = await database;
    return await db.update(
      tableTimetable,
      entry.toMap(),
      where: 'id = ?',
      whereArgs: [entry.id],
    );
  }

  Future<int> deleteTimetableEntry(int id) async {
    Database db = await database;
    return await db.delete(tableTimetable, where: 'id = ?', whereArgs: [id]);
  }

  Future<List<TimetableEntry>> getTimetableEntriesByGroupId(
    String groupId,
  ) async {
    Database db = await database;
    final res = await db.query(
      tableTimetable,
      where: 'groupId = ?',
      whereArgs: [groupId],
    );
    return res.isNotEmpty
        ? res.map((e) => TimetableEntry.fromMap(e)).toList()
        : [];
  }

  Future<List<TimetableEntry>> getTimetableEntriesForDay(
    int dayOfWeek,
    int scheduleId,
  ) async {
    Database db = await database;
    final res = await db.query(
      tableTimetable,
      where: 'dayOfWeek = ? AND scheduleId = ?',
      whereArgs: [dayOfWeek, scheduleId],
      orderBy: 'startTime ASC',
    );
    return res.isNotEmpty
        ? res.map((e) => TimetableEntry.fromMap(e)).toList()
        : [];
  }

  Future<List<TimetableEntry>> getAllTimetableEntries(int scheduleId) async {
    Database db = await database;
    final res = await db.query(
      tableTimetable,
      where: 'scheduleId = ?',
      whereArgs: [scheduleId],
      orderBy: 'dayOfWeek, startTime ASC',
    );
    return res.isNotEmpty
        ? res.map((e) => TimetableEntry.fromMap(e)).toList()
        : [];
  }

  Future<int> insertScheduleException(ScheduleException exception) async {
    Database db = await database;
    return await db.insert(tableScheduleExceptions, exception.toMap());
  }

  Future<int> deleteScheduleException(int id) async {
    Database db = await database;
    return await db.delete(
      tableScheduleExceptions,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<ScheduleException>> getScheduleExceptionsForDateRange(
    DateTime start,
    DateTime end,
    int scheduleId,
  ) async {
    Database db = await database;
    final res = await db.query(
      tableScheduleExceptions,
      where: 'date BETWEEN ? AND ? AND scheduleId = ?',
      whereArgs: [
        start.toIso8601String().substring(0, 10),
        end.toIso8601String().substring(0, 10),
        scheduleId,
      ],
    );
    return res.isNotEmpty
        ? res.map((e) => ScheduleException.fromMap(e)).toList()
        : [];
  }

  Future<int> insertSchedule(Schedule schedule) async {
    Database db = await database;
    return await db.insert(tableSchedules, schedule.toMap());
  }

  Future<List<Schedule>> getAllSchedules() async {
    Database db = await database;
    final res = await db.query(tableSchedules, orderBy: 'name ASC');
    return res.isNotEmpty ? res.map((s) => Schedule.fromMap(s)).toList() : [];
  }

  Future<int> updateSchedule(Schedule schedule) async {
    Database db = await database;
    return await db.update(
      tableSchedules,
      schedule.toMap(),
      where: 'id = ?',
      whereArgs: [schedule.id],
    );
  }

  Future<int> deleteSchedule(int id) async {
    Database db = await database;
    return await db.delete(tableSchedules, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearAllData() async {
    Database db = await database;
    await _dropAllTables(db);
    await _createAllTables(db);
  }

  Future<List<Map<String, dynamic>>> getAllRecordsAsMaps() async {
    Database db = await database;
    return await db.query(tableRecords, orderBy: 'timestamp DESC');
  }

  Future<Map<String, dynamic>> getAllDataForBackup() async {
    final db = await database;
    final tables = {
      tableDepartments: await db.query(tableDepartments),
      tableSchedules: await db.query(tableSchedules),
      tableTeachers: await db.query(tableTeachers),
      tableSubjects: await db.query(tableSubjects),
      tableTimetable: await db.query(tableTimetable),
      tableScheduleExceptions: await db.query(tableScheduleExceptions),
      tableRecords: await db.query(tableRecords),
      tableModalitySuggestions: await db.query(tableModalitySuggestions),
    };
    return tables;
  }

  Future<Map<int, int>> restoreBackup(Map<String, dynamic> dbData) async {
    final db = await database;
    final scheduleIdMap = <int, int>{}; // Map old schedule IDs to new ones

    return await db.transaction((txn) async {
      // 1. Clear all existing data
      await _dropAllTables(
        txn,
      ); // Pass txn to ensure it's part of the transaction
      await _createAllTables(txn); // Pass txn to recreate tables

      // 2. Restore Departments
      final deptIdMap = <int, int>{};
      for (var row in (dbData[tableDepartments] as List? ?? [])) {
        final oldId = row['id'];
        final newDept = Department.fromMap(row)..id = null;
        final newId = await txn.insert(tableDepartments, newDept.toMap());
        deptIdMap[oldId] = newId;
      }

      // 3. Restore Modality Suggestions
      for (var row in (dbData[tableModalitySuggestions] as List? ?? [])) {
        await txn.insert(tableModalitySuggestions, row as Map<String, Object?>);
      }

      // 4. Restore Schedules
      // Note: _createAllTables inserts a default schedule. We should remove it or manage overlap.
      // Since we dropped tables, we have a fresh start.
      // However, _createAllTables inserts 'Default Schedule'. Let's delete it to match backup exactly if needed,
      // or we can keep it if the backup doesn't have it.
      // Easiest is to delete what _createAllTables made to ensure clean slate.
      await txn.delete(tableSchedules);

      for (var row in (dbData[tableSchedules] as List? ?? [])) {
        final oldId = row['id'];
        final newSchedule = Schedule.fromMap(row)..id = null;
        final newId = await txn.insert(tableSchedules, newSchedule.toMap());
        scheduleIdMap[oldId] = newId;
      }

      // 5. Restore Teachers
      final teacherIdMap = <int, int>{};
      for (var row in (dbData[tableTeachers] as List? ?? [])) {
        final oldId = row['id'];
        final newTeacher = Teacher.fromMap(row)
          ..id = null
          ..departmentId = deptIdMap[row['departmentId']]!;
        final newId = await txn.insert(tableTeachers, newTeacher.toMap());
        teacherIdMap[oldId] = newId;
      }

      // 6. Restore Subjects
      final subjectIdMap = <int, int>{};
      for (var row in (dbData[tableSubjects] as List? ?? [])) {
        final oldId = row['id'];
        final newSubject = Subject.fromMap(row)
          ..id = null
          ..departmentId = deptIdMap[row['departmentId']]!;
        final newId = await txn.insert(tableSubjects, newSubject.toMap());
        subjectIdMap[oldId] = newId;
      }

      // 7. Restore Timetable
      final timetableIdMap = <int, int>{};
      for (var row in (dbData[tableTimetable] as List? ?? [])) {
        final oldId = row['id'];
        final oldEntry = TimetableEntry.fromMap(row);
        final newEntry = TimetableEntry(
          subjectId: subjectIdMap[oldEntry.subjectId]!,
          dayOfWeek: oldEntry.dayOfWeek,
          startTime: oldEntry.startTime,
          endTime: oldEntry.endTime,
          teacherId: oldEntry.teacherId == null
              ? null
              : teacherIdMap[oldEntry.teacherId],
          modality: oldEntry.modality,
          scheduleId: scheduleIdMap[oldEntry.scheduleId]!,
          classCount: oldEntry.classCount,
          groupId: oldEntry.groupId,
        );
        final newId = await txn.insert(tableTimetable, newEntry.toMap());
        timetableIdMap[oldId] = newId;
      }

      // 8. Restore Schedule Exceptions
      final scheduleExceptionIdMap = <int, int>{};
      for (var row in (dbData[tableScheduleExceptions] as List? ?? [])) {
        final oldId = row['id'];
        final oldException = ScheduleException.fromMap(row);
        final newException = ScheduleException(
          date: oldException.date,
          status: oldException.status,
          scheduleId: scheduleIdMap[oldException.scheduleId]!,
          timetableId: oldException.timetableId == null
              ? null
              : timetableIdMap[oldException.timetableId],
          subjectId: oldException.subjectId == null
              ? null
              : subjectIdMap[oldException.subjectId],
          startTime: oldException.startTime,
          endTime: oldException.endTime,
          teacherId: oldException.teacherId == null
              ? null
              : teacherIdMap[oldException.teacherId],
          modality: oldException.modality,
        );
        final newId = await txn.insert(
          tableScheduleExceptions,
          newException.toMap(),
        );
        scheduleExceptionIdMap[oldId] = newId;
      }

      // 9. Restore Records
      for (var row in (dbData[tableRecords] as List? ?? [])) {
        final oldRecord = AttendanceRecord.fromMap(row);
        final newRecord = AttendanceRecord(
          subjectId: subjectIdMap[oldRecord.subjectId]!,
          timestamp: oldRecord.timestamp,
          status: oldRecord.status,
          remark: oldRecord.remark,
          teacherId: oldRecord.teacherId == null
              ? null
              : teacherIdMap[oldRecord.teacherId],
          modality: oldRecord.modality,
          classCount: oldRecord.classCount,
          objective: oldRecord.objective,
          startTime: oldRecord.startTime,
          endTime: oldRecord.endTime,
          timetableEntryId: oldRecord.timetableEntryId == null
              ? null
              : timetableIdMap[oldRecord.timetableEntryId],
          scheduleExceptionId: oldRecord.scheduleExceptionId == null
              ? null
              : scheduleExceptionIdMap[oldRecord.scheduleExceptionId],
        );
        await txn.insert(tableRecords, newRecord.toMap());
      }

      return scheduleIdMap;
    });
  }
}
