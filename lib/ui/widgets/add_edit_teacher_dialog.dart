import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/teacher.dart';
import '../../providers/teacher_provider.dart';

class AddEditTeacherDialog extends StatefulWidget {
  final Teacher? teacher;
  const AddEditTeacherDialog({super.key, this.teacher});

  @override
  State<AddEditTeacherDialog> createState() => _AddEditTeacherDialogState();
}

class _AddEditTeacherDialogState extends State<AddEditTeacherDialog> {
  final _formKey = GlobalKey<FormState>();
  final _teacherNameController = TextEditingController();
  int? _selectedDepartmentId;

  @override
  void initState() {
    super.initState();
    if (widget.teacher != null) {
      _teacherNameController.text = widget.teacher!.name;
      _selectedDepartmentId = widget.teacher!.departmentId;
    }
  }

  void _submit() async {
    if (_formKey.currentState!.validate()) {
      final teacherProvider = context.read<TeacherProvider>();
      final navigator = Navigator.of(context);

      final teacher = Teacher(
        id: widget.teacher?.id,
        name: _teacherNameController.text.trim(),
        departmentId: _selectedDepartmentId!,
      );

      if (widget.teacher == null) {
        await teacherProvider.addTeacher(teacher);
      } else {
        await teacherProvider.updateTeacher(teacher);
      }

      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.teacher != null;
    return AlertDialog(
      title: Text(isEditing ? 'Edit Teacher' : 'Add New Teacher'),
      content: Consumer<TeacherProvider>(
        builder: (context, provider, child) {
          // Defensively check if the selected department ID exists in the list
          if (_selectedDepartmentId != null &&
              !provider.departments.any((d) => d.id == _selectedDepartmentId)) {
            _selectedDepartmentId = null;
          }

          return Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: _teacherNameController,
                    decoration: const InputDecoration(
                      labelText: 'Teacher Name',
                    ),
                    validator: (value) =>
                        value!.trim().isEmpty ? 'Please enter a name' : null,
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    value: _selectedDepartmentId,
                    decoration: const InputDecoration(labelText: 'Department'),
                    items: provider.departments
                        .map(
                          (dept) => DropdownMenuItem(
                            value: dept.id,
                            child: Text(dept.name),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedDepartmentId = value;
                      });
                    },
                    validator: (value) =>
                        value == null ? 'Please select a department' : null,
                  ),
                ],
              ),
            ),
          );
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(isEditing ? 'Save Changes' : 'Save Teacher'),
        ),
      ],
    );
  }
}
