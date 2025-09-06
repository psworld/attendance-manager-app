import 'package:attendance_manager_app/models/department.dart';
import 'package:attendance_manager_app/models/teacher.dart';
import 'package:attendance_manager_app/providers/teacher_provider.dart';
import 'package:attendance_manager_app/ui/widgets/add_edit_department_dialog.dart';
import 'package:attendance_manager_app/ui/widgets/add_edit_teacher_dialog.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class ManagementDashboardScreen extends StatelessWidget {
  const ManagementDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Management Dashboard'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.business), text: 'Departments'),
              Tab(icon: Icon(Icons.person), text: 'Teachers'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _DepartmentsManagementTab(),
            _TeachersManagementTab(),
          ],
        ),
      ),
    );
  }
}

class _DepartmentsManagementTab extends StatelessWidget {
  const _DepartmentsManagementTab();

  void _confirmDelete(BuildContext context, Department department) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Department?'),
        content: Text(
            'Are you sure you want to delete "${department.name}"? This will also delete all associated subjects and teachers. This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await context.read<TeacherProvider>().deleteDepartment(department.id!); 
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TeacherProvider>();
    final departments = provider.departments;

    return Scaffold(
      body: ListView.builder(
        itemCount: departments.length,
        itemBuilder: (context, index) {
          final department = departments[index];
          return ListTile(
            title: Text(department.name),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => showDialog(
                    context: context,
                    builder: (_) => AddEditDepartmentDialog(department: department),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () => _confirmDelete(context, department),
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showDialog(context: context, builder: (_) => const AddEditDepartmentDialog()),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _TeachersManagementTab extends StatelessWidget {
  const _TeachersManagementTab();

  void _confirmDelete(BuildContext context, Teacher teacher) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Teacher?'),
        content: Text(
            'Are you sure you want to delete "${teacher.name}"? Their records will be kept but unassigned from this teacher.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await context.read<TeacherProvider>().deleteTeacher(teacher.id!); 
    }
  }


  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TeacherProvider>();
    final teachers = provider.teachers;

    return Scaffold(
      body: ListView.builder(
        itemCount: teachers.length,
        itemBuilder: (context, index) {
          final teacher = teachers[index];
          return ListTile(
            title: Text(teacher.name),
            subtitle: Text(teacher.departmentName ?? 'No Department'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => showDialog(
                    context: context,
                    builder: (_) => AddEditTeacherDialog(teacher: teacher),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () => _confirmDelete(context, teacher),
                ),
              ],
            ),
          );
        },
      ),
       floatingActionButton: FloatingActionButton(
        onPressed: () => showDialog(context: context, builder: (_) => const AddEditTeacherDialog()),
        child: const Icon(Icons.person_add),
      ),
    );
  }
}
