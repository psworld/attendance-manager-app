import 'package:attendance_manager_app/db/database_helper.dart';
import 'package:attendance_manager_app/models/department.dart';

/// Abstract repository to define the contract for department data operations.
abstract class DepartmentRepository {
  Future<List<Department>> getAllDepartments();
  Future<int> addDepartment(Department department);
  Future<void> updateDepartment(Department department);
  Future<void> deleteDepartment(int id);
}

/// Local implementation of the DepartmentRepository using SQLite.
class LocalDepartmentRepository implements DepartmentRepository {
  final DatabaseHelper _dbHelper;

  LocalDepartmentRepository(this._dbHelper);

  @override
  Future<List<Department>> getAllDepartments() async {
    final db = await _dbHelper.database;
    final res = await db.query(DatabaseHelper.tableDepartments, orderBy: 'name ASC');
    return res.isNotEmpty ? res.map((c) => Department.fromMap(c)).toList() : [];
  }

  @override
  Future<int> addDepartment(Department department) async {
    final db = await _dbHelper.database;
    return await db.insert(DatabaseHelper.tableDepartments, department.toMap());
  }

  @override
  Future<void> updateDepartment(Department department) async {
    final db = await _dbHelper.database;
    await db.update(DatabaseHelper.tableDepartments, department.toMap(), where: 'id = ?', whereArgs: [department.id]);
  }

  @override
  Future<void> deleteDepartment(int id) async {
    final db = await _dbHelper.database;
    await db.delete(DatabaseHelper.tableDepartments, where: 'id = ?', whereArgs: [id]);
  }
}
