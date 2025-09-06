import 'package:attendance_manager_app/db/database_helper.dart';
import 'package:attendance_manager_app/models/subject.dart';

/// Abstract repository to define the contract for subject data operations.
abstract class SubjectRepository {
  Future<List<Subject>> getAllSubjects();
  Future<List<Subject>> getSubjectsForDepartment(int departmentId);
  Future<int> addSubject(Subject subject);
  Future<void> updateSubject(Subject subject);
  Future<void> deleteSubject(int id);
}

/// Local implementation of the SubjectRepository using SQLite.
class LocalSubjectRepository implements SubjectRepository {
  final DatabaseHelper _dbHelper;

  LocalSubjectRepository(this._dbHelper);

  @override
  Future<List<Subject>> getAllSubjects() async {
    final db = await _dbHelper.database;
    final res = await db.query(DatabaseHelper.tableSubjects, orderBy: 'name ASC');
    return res.isNotEmpty ? res.map((c) => Subject.fromMap(c)).toList() : [];
  }

  @override
  Future<List<Subject>> getSubjectsForDepartment(int departmentId) async {
    final db = await _dbHelper.database;
    final res = await db.query(DatabaseHelper.tableSubjects, where: 'departmentId = ?', whereArgs: [departmentId], orderBy: 'name ASC');
    return res.isNotEmpty ? res.map((c) => Subject.fromMap(c)).toList() : [];
  }

  @override
  Future<int> addSubject(Subject subject) async {
    final db = await _dbHelper.database;
    return await db.insert(DatabaseHelper.tableSubjects, subject.toMap());
  }

  @override
  Future<void> updateSubject(Subject subject) async {
    final db = await _dbHelper.database;
    await db.update(DatabaseHelper.tableSubjects, subject.toMap(), where: 'id = ?', whereArgs: [subject.id]);
  }

  @override
  Future<void> deleteSubject(int id) async {
    final db = await _dbHelper.database;
    await db.delete(DatabaseHelper.tableSubjects, where: 'id = ?', whereArgs: [id]);
  }
}
