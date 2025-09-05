import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/department.dart';
import '../../models/teacher.dart';
import '../../providers/teacher_provider.dart';

class AddTeacherDialog extends StatefulWidget {
  const AddTeacherDialog({super.key});

  @override
  State<AddTeacherDialog> createState() => _AddTeacherDialogState();
}

class _AddTeacherDialogState extends State<AddTeacherDialog> {
  final _formKey = GlobalKey<FormState>();
  final _teacherNameController = TextEditingController();
  final _newDepartmentController = TextEditingController();
  int? _selectedDepartmentId;

  void _submit() async {
    if (_formKey.currentState!.validate()) {
      final teacherProvider = Provider.of<TeacherProvider>(context, listen: false);
      if (_selectedDepartmentId == -1) { // New department
        final newDeptName = _newDepartmentController.text.trim();
        if (newDeptName.isNotEmpty) {
          final newDept = Department(name: newDeptName);
          final newDeptId = await teacherProvider.addDepartment(newDept);
          _selectedDepartmentId = newDeptId;
        } else {
          return; // Don't submit without department name
        }
      }

      final newTeacher = Teacher(
        name: _teacherNameController.text.trim(),
        departmentId: _selectedDepartmentId!,
        // imagePath can be added here using image_picker
      );
      await teacherProvider.addTeacher(newTeacher);
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add New Teacher'),
      content: Consumer<TeacherProvider>(
        builder: (context, provider, child) {
          return Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: _teacherNameController,
                    decoration: const InputDecoration(labelText: 'Teacher Name'),
                    validator: (value) =>
                        value!.trim().isEmpty ? 'Please enter a name' : null,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    initialValue: _selectedDepartmentId,
                    decoration: const InputDecoration(labelText: 'Department'),
                    items: [
                      ...provider.departments.map((dept) => DropdownMenuItem(
                            value: dept.id,
                            child: Text(dept.name),
                          )),
                      const DropdownMenuItem(
                        value: -1, // Sentinel value for 'Add New'
                        child: Text('+ Add New Department'),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _selectedDepartmentId = value;
                      });
                    },
                    validator: (value) =>
                        value == null ? 'Please select a department' : null,
                  ),
                  if (_selectedDepartmentId == -1)
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: TextFormField(
                        controller: _newDepartmentController,
                        decoration: const InputDecoration(
                            labelText: 'New Department Name'),
                        validator: (value) =>
                            _selectedDepartmentId == -1 && value!.trim().isEmpty
                                ? 'Cannot be empty'
                                : null,
                      ),
                    ),
                    // TODO: Add image picker button here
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
          child: const Text('Save Teacher'),
        ),
      ],
    );
  }
}
