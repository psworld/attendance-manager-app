import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../models/department.dart';
import '../models/teacher.dart';

class TeacherProvider extends ChangeNotifier {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  List<Department> _departments = [];
  List<Teacher> _teachers = [];
  List<String> _modalitySuggestions = [];

  List<Department> get departments => _departments;
  List<Teacher> get teachers => _teachers;
  List<String> get modalitySuggestions => _modalitySuggestions;

  TeacherProvider() {
    fetchAllData();
  }

  Future<void> fetchAllData() async {
    await fetchDepartments();
    await fetchTeachers();
    await fetchModalitySuggestions();
  }

  Future<void> fetchDepartments() async {
    _departments = await _dbHelper.getAllDepartments();
    notifyListeners();
  }

  Future<int> addDepartment(Department department) async {
    final id = await _dbHelper.insertDepartment(department);
    await fetchDepartments();
    return id;
  }

  Future<void> updateDepartment(Department department) async {
    await _dbHelper.updateDepartment(department);
    await fetchAllData(); // Refetch all because teacher department names might change
  }

  Future<void> deleteDepartment(int id) async {
    await _dbHelper.deleteDepartment(id);
    await fetchAllData(); // Refetch all because teachers and subjects might be gone
  }

  Future<void> fetchTeachers() async {
    final teachersData = await _dbHelper.getAllTeachers();
    final departmentsData = await _dbHelper.getAllDepartments();

    // Create a map for quick lookup
    final departmentMap = {for (var d in departmentsData) d.id: d.name};

    _teachers = teachersData.map((teacher) {
      teacher.departmentName = departmentMap[teacher.departmentId] ?? 'Unknown';
      return teacher;
    }).toList();

    notifyListeners();
  }

  Future<List<Teacher>> getTeachersForDepartment(int departmentId) async {
    final teachersData = await _dbHelper.getTeachersForDepartment(departmentId);
    // We can get the department name from the existing list of departments
    final departmentName = getDepartmentName(departmentId) ?? 'Unknown';

    return teachersData.map((teacher) {
      teacher.departmentName = departmentName;
      return teacher;
    }).toList();
  }

  Future<void> addTeacher(Teacher teacher) async {
    await _dbHelper.insertTeacher(teacher);
    await fetchTeachers();
  }

  Future<void> updateTeacher(Teacher teacher) async {
    await _dbHelper.updateTeacher(teacher);
    await fetchTeachers();
  }

  Future<void> deleteTeacher(int id) async {
    await _dbHelper.deleteTeacher(id);
    await fetchTeachers();
  }

  String? getDepartmentName(int departmentId) {
    try {
      return _departments.firstWhere((d) => d.id == departmentId).name;
    } catch (e) {
      return null;
    }
  }

  Teacher? getTeacherById(int teacherId) {
     try {
      return _teachers.firstWhere((t) => t.id == teacherId);
    } catch (e) {
      return null;
    }
  }

  Future<void> fetchModalitySuggestions() async {
    _modalitySuggestions = await _dbHelper.getAllModalitySuggestions();
    notifyListeners();
  }

  Future<void> addModalitySuggestion(String name) async {
    await _dbHelper.insertModalitySuggestion(name);
    await fetchModalitySuggestions();
  }

  Future<void> deleteModalitySuggestion(String name) async {
    await _dbHelper.deleteModalitySuggestion(name);
    await fetchModalitySuggestions();
  }

  Future<void> clearAllData() async {
    await _dbHelper.clearAllData();
    _departments = [];
    _teachers = [];
    _modalitySuggestions = [];
    notifyListeners();
  }
}
