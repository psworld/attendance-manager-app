import 'package:attendance_manager_app/db/database_helper.dart';
import 'package:sqflite/sqflite.dart';

/// Abstract repository to define the contract for modality data operations.
abstract class ModalityRepository {
  Future<List<String>> getAllModalitySuggestions();
  Future<void> addModalitySuggestion(String name);
  Future<void> deleteModalitySuggestion(String name);
}

/// Local implementation of the ModalityRepository using SQLite.
class LocalModalityRepository implements ModalityRepository {
  final DatabaseHelper _dbHelper;

  LocalModalityRepository(this._dbHelper);

  @override
  Future<List<String>> getAllModalitySuggestions() async {
    final db = await _dbHelper.database;
    final res = await db.query(DatabaseHelper.tableModalitySuggestions, orderBy: 'name ASC');
    return res.isNotEmpty ? res.map((m) => m['name'] as String).toList() : [];
  }

  @override
  Future<void> addModalitySuggestion(String name) async {
    final db = await _dbHelper.database;
    await db.insert(DatabaseHelper.tableModalitySuggestions, {'name': name}, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  @override
  Future<void> deleteModalitySuggestion(String name) async {
    final db = await _dbHelper.database;
    await db.delete(DatabaseHelper.tableModalitySuggestions, where: 'name = ?', whereArgs: [name]);
  }
}
