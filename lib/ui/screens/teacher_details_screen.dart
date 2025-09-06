import 'package:attendance_manager_app/models/teacher.dart';
import 'package:attendance_manager_app/providers/teacher_provider.dart';
import 'package:attendance_manager_app/ui/widgets/add_edit_teacher_dialog.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class TeacherDetailsScreen extends StatefulWidget {
  final Teacher teacher;

  const TeacherDetailsScreen({super.key, required this.teacher});

  @override
  State<TeacherDetailsScreen> createState() => _TeacherDetailsScreenState();
}

class _TeacherDetailsScreenState extends State<TeacherDetailsScreen> {
  late Teacher _currentTeacher;

  @override
  void initState() {
    super.initState();
    _currentTeacher = widget.teacher;
  }

  Future<void> _editTeacher() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AddEditTeacherDialog(teacher: _currentTeacher),
    );

    if (result == true && mounted) {
      // Refetch the teacher's data to show updates
      final provider = context.read<TeacherProvider>();
      final updatedTeachers = await provider.getTeachersForDepartment(
        _currentTeacher.departmentId,
      );
      final updatedTeacher = updatedTeachers.firstWhere(
        (t) => t.id == _currentTeacher.id,
      );
      setState(() {
        _currentTeacher = updatedTeacher;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    // Find the department name from the provider
    final department = context
        .watch<TeacherProvider>()
        .departments
        .where((d) => d.id == _currentTeacher.departmentId)
        .firstOrNull;

    final departmentName = department?.name ?? 'N/A';

    return Scaffold(
      appBar: AppBar(
        title: Text(_currentTeacher.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: _editTeacher,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: CircleAvatar(
                radius: 60,
                backgroundColor: colorScheme.primaryContainer,
                // In a real app, you'd use Image.file(_currentTeacher.imagePath) or Image.network
                // For now, a placeholder icon is used.
                child: Icon(
                  Icons.person_outline,
                  size: 70,
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                _currentTeacher.name,
                style: textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (_currentTeacher.designation?.isNotEmpty ?? false)
              Center(
                child: Text(
                  _currentTeacher.designation!,
                  style: textTheme.titleLarge?.copyWith(
                    color: colorScheme.primary,
                  ),
                ),
              ),
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 16),
            _buildInfoTile(
              Icons.business_outlined,
              'Department',
              departmentName,
            ),
            const SizedBox(height: 24),
            if (_currentTeacher.remarks?.isNotEmpty ?? false) ...[
              Text('Remarks', style: textTheme.titleMedium),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12.0),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(8.0),
                ),
                child: Text(
                  _currentTeacher.remarks!,
                  style: textTheme.bodyLarge,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoTile(IconData icon, String title, String subtitle) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
      title: Text(title, style: Theme.of(context).textTheme.titleSmall),
      subtitle: Text(
        subtitle,
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
      ),
    );
  }
}
