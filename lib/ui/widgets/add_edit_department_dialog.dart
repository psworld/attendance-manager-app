import 'package:attendance_manager_app/models/department.dart';
import 'package:attendance_manager_app/providers/teacher_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AddEditDepartmentDialog extends StatefulWidget {
  final Department? department;
  const AddEditDepartmentDialog({super.key, this.department});

  @override
  State<AddEditDepartmentDialog> createState() => _AddEditDepartmentDialogState();
}

class _AddEditDepartmentDialogState extends State<AddEditDepartmentDialog> {
  final _formKey = GlobalKey<FormState>();
  late String _name;

  @override
  void initState() {
    super.initState();
    _name = widget.department?.name ?? '';
  }

  void _submit() async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      final provider = context.read<TeacherProvider>();
      final navigator = Navigator.of(context);
      if (widget.department == null) {
        await provider.addDepartment(Department(name: _name));
      } else {
        final updatedDept = widget.department!;
        updatedDept.name = _name;
        await provider.updateDepartment(updatedDept);
      }
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.department != null;
    return AlertDialog(
      title: Text(isEditing ? 'Edit Department' : 'Add Department'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          initialValue: _name,
          decoration: const InputDecoration(labelText: 'Department Name'),
          validator: (value) => value!.trim().isEmpty ? 'Please enter a name' : null,
          onSaved: (value) => _name = value!.trim(),
          textCapitalization: TextCapitalization.words,
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(onPressed: _submit, child: Text(isEditing ? 'Save' : 'Add')),
      ],
    );
  }
}
