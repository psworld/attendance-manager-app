import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/teacher.dart';
import '../../providers/teacher_provider.dart';

class AddEditTeacherDialog extends StatefulWidget {
  final Teacher? teacher;
  final int? initialDepartmentId;
  const AddEditTeacherDialog({
    super.key,
    this.teacher,
    this.initialDepartmentId,
  });

  @override
  State<AddEditTeacherDialog> createState() => _AddEditTeacherDialogState();
}

class _AddEditTeacherDialogState extends State<AddEditTeacherDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _designationController = TextEditingController();
  final _remarksController = TextEditingController();
  int? _selectedDepartmentId;

  @override
  void initState() {
    super.initState();
    if (widget.teacher != null) {
      _nameController.text = widget.teacher!.name;
      _designationController.text = widget.teacher!.designation ?? '';
      _remarksController.text = widget.teacher!.remarks ?? '';
    }
    _selectedDepartmentId =
        widget.teacher?.departmentId ?? widget.initialDepartmentId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _designationController.dispose();
    _remarksController.dispose();
    super.dispose();
  }

  void _submit() async {
    if (_formKey.currentState!.validate()) {
      final teacherProvider = context.read<TeacherProvider>();
      final navigator = Navigator.of(context);

      final teacher = Teacher(
        id: widget.teacher?.id,
        name: _nameController.text.trim(),
        departmentId: _selectedDepartmentId!,
        designation: _designationController.text.trim(),
        remarks: _remarksController.text.trim(),
        // Preserve existing image path if any
        imagePath: widget.teacher?.imagePath,
      );

      if (widget.teacher == null) {
        await teacherProvider.addTeacher(teacher);
      } else {
        await teacherProvider.updateTeacher(teacher);
      }

      navigator.pop(true); // Pop with a result to indicate success
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.teacher != null;
    return AlertDialog(
      title: Text(isEditing ? 'Edit Teacher' : 'Add New Teacher'),
      content: Consumer<TeacherProvider>(
        builder: (context, provider, child) {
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
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Teacher Name',
                    ),
                    validator: (value) =>
                        value!.trim().isEmpty ? 'Please enter a name' : null,
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _designationController,
                    decoration: const InputDecoration(
                      labelText: 'Designation (e.g., Professor)',
                    ),
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    initialValue: _selectedDepartmentId,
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
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _remarksController,
                    decoration: const InputDecoration(labelText: 'Remarks'),
                    textCapitalization: TextCapitalization.sentences,
                    maxLines: 3,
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
