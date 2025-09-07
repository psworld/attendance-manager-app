import 'package:attendance_manager_app/repositories/department_repository.dart';
import 'package:attendance_manager_app/repositories/modality_repository.dart';
import 'package:attendance_manager_app/repositories/teacher_repository.dart';
import 'package:flutter/material.dart';
import '../models/department.dart';
import '../models/teacher.dart';

class TeacherProvider extends ChangeNotifier {
  final DepartmentRepository _departmentRepository;
  final TeacherRepository _teacherRepository;
  final ModalityRepository _modalityRepository;

  List<Department> _departments = [];
  List<Teacher> _teachers = [];
  List<String> _modalitySuggestions = [];

  List<Department> get departments => _departments;
  List<Teacher> get teachers => _teachers;
  List<String> get modalitySuggestions => _modalitySuggestions;

  TeacherProvider({
    required DepartmentRepository departmentRepository,
    required TeacherRepository teacherRepository,
    required ModalityRepository modalityRepository,
  })  : _departmentRepository = departmentRepository,
        _teacherRepository = teacherRepository,
        _modalityRepository = modalityRepository {
    // Initial fetch is now triggered by the ProxyProvider update
    fetchAllData();
  }

  void clearData() {
    _departments = [];
    _teachers = [];
    _modalitySuggestions = [];
    notifyListeners();
  }

  Future<void> fetchAllData() async {
    await fetchDepartments();
    await fetchTeachers();
    await fetchModalitySuggestions();
  }

  Future<void> fetchDepartments() async {
    _departments = await _departmentRepository.getAllDepartments();
    notifyListeners();
  }

  Future<int> addDepartment(Department department) async {
    final id = await _departmentRepository.addDepartment(department);
    await fetchDepartments();
    return id;
  }

  Future<void> updateDepartment(Department department) async {
    await _departmentRepository.updateDepartment(department);
    await fetchAllData();
  }

  Future<void> deleteDepartment(int id) async {
    await _departmentRepository.deleteDepartment(id);
    await fetchAllData();
  }

  Future<void> fetchTeachers() async {
    final teachersData = await _teacherRepository.getAllTeachers();
    final departmentsData = await _departmentRepository.getAllDepartments();

    final departmentMap = {for (var d in departmentsData) d.id: d.name};

    _teachers = teachersData.map((teacher) {
      teacher.departmentName = departmentMap[teacher.departmentId] ?? 'Unknown';
      return teacher;
    }).toList();

    notifyListeners();
  }

  Future<List<Teacher>> getTeachersForDepartment(int departmentId) async {
    final teachersData =
        await _teacherRepository.getTeachersForDepartment(departmentId);
    final departmentName = getDepartmentName(departmentId) ?? 'Unknown';

    return teachersData.map((teacher) {
      teacher.departmentName = departmentName;
      return teacher;
    }).toList();
  }

  Future<int> addTeacher(Teacher teacher) async {
    final id = await _teacherRepository.addTeacher(teacher);
    await fetchTeachers();
    return id;
  }

  Future<void> updateTeacher(Teacher teacher) async {
    await _teacherRepository.updateTeacher(teacher);
    await fetchTeachers();
  }

  Future<void> deleteTeacher(int id) async {
    await _teacherRepository.deleteTeacher(id);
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
    _modalitySuggestions = await _modalityRepository.getAllModalitySuggestions();
    notifyListeners();
  }

  Future<void> addModalitySuggestion(String name) async {
    await _modalityRepository.addModalitySuggestion(name);
    await fetchModalitySuggestions();
  }

  Future<void> deleteModalitySuggestion(String name) async {
    await _modalityRepository.deleteModalitySuggestion(name);
    await fetchModalitySuggestions();
  }
}
