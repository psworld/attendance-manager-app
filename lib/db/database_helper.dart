import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/attendance_record.dart';
import '../models/subject.dart';

class DatabaseHelper {
  static const _databaseName = "Attendance.db";
  static const _databaseVersion = 1;

  static const tableSubjects = 'subjects';
  static const tableRecords = 'records';

  // make this a singleton class
  DatabaseHelper._privateConstructor();
  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();

  static Database? _database;
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  _initDatabase() async {
    String path = join(await getDatabasesPath(), _databaseName);
    return await openDatabase(path,
        version: _databaseVersion, onCreate: _onCreate);
  }

  Future _onCreate(Database db, int version) async {
    await db.execute('''
          CREATE TABLE $tableSubjects (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            attendedClasses INTEGER NOT NULL,
            totalClasses INTEGER NOT NULL,
            requiredPercentage INTEGER NOT NULL
          )
          ''');
    await db.execute('''
          CREATE TABLE $tableRecords (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            subjectId INTEGER NOT NULL,
            timestamp TEXT NOT NULL,
            status TEXT NOT NULL,
            FOREIGN KEY (subjectId) REFERENCES $tableSubjects (id) ON DELETE CASCADE
          )
          ''');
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

  Future<List<AttendanceRecord>> getRecordsForSubject(int subjectId) async {
    Database db = await instance.database;
    final res = await db.query(tableRecords,
        where: 'subjectId = ?', whereArgs: [subjectId], orderBy: 'timestamp DESC');
    return res.isNotEmpty ? res.map((c) => AttendanceRecord.fromMap(c)).toList() : [];
  }

  Future<int> deleteRecord(int id) async {
    Database db = await instance.database;
    return await db.delete(tableRecords, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearAllData() async {
    Database db = await instance.database;
    await db.delete(tableRecords);
    await db.delete(tableSubjects);
  }
}
