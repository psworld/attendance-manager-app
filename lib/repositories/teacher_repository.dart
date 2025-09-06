import 'package:attendance_manager_app/db/database_helper.dart';
import 'package:attendance_manager_app/models/teacher.dart';

/// Abstract repository to define the contract for teacher data operations.
abstract class TeacherRepository {
  Future<List<Teacher>> getAllTeachers();
  Future<List<Teacher>> getTeachersForDepartment(int departmentId);
  Future<int> addTeacher(Teacher teacher);
  Future<void> updateTeacher(Teacher teacher);
  Future<void> deleteTeacher(int id);
}

/// Local implementation of the TeacherRepository using SQLite.
class LocalTeacherRepository implements TeacherRepository {
  final DatabaseHelper _dbHelper;

  LocalTeacherRepository(this._dbHelper);

  @override
  Future<List<Teacher>> getAllTeachers() async {
    final db = await _dbHelper.database;
    final res = await db.query(DatabaseHelper.tableTeachers, orderBy: 'name ASC');
    return res.isNotEmpty ? res.map((c) => Teacher.fromMap(c)).toList() : [];
  }

  @override
  Future<List<Teacher>> getTeachersForDepartment(int departmentId) async {
    final db = await _dbHelper.database;
    final res = await db.query(DatabaseHelper.tableTeachers, where: 'departmentId = ?', whereArgs: [departmentId], orderBy: 'name ASC');
    return res.isNotEmpty ? res.map((c) => Teacher.fromMap(c)).toList() : [];
  }

  @override
  Future<int> addTeacher(Teacher teacher) async {
    final db = await _dbHelper.database;
    return await db.insert(DatabaseHelper.tableTeachers, teacher.toMap());
  }

  @override
  Future<void> updateTeacher(Teacher teacher) async {
    final db = await _dbHelper.database;
    await db.update(DatabaseHelper.tableTeachers, teacher.toMap(), where: 'id = ?', whereArgs: [teacher.id]);
  }

  @override
  Future<void> deleteTeacher(int id) async {
    final db = await _dbHelper.database;
    await db.delete(DatabaseHelper.tableTeachers, where: 'id = ?', whereArgs: [id]);
  }
}
