import 'package:attendance_manager_app/models/department.dart';
import 'package:attendance_manager_app/providers/teacher_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/subject.dart';
import '../../providers/subject_provider.dart';

class AddEditSubjectDialog extends StatefulWidget {
  final Subject? subject;
  final int? initialDepartmentId;

  const AddEditSubjectDialog({
    super.key,
    this.subject,
    this.initialDepartmentId,
  });

  @override
  State<AddEditSubjectDialog> createState() => _AddEditSubjectDialogState();
}

class _AddEditSubjectDialogState extends State<AddEditSubjectDialog> {
  final _formKey = GlobalKey<FormState>();
  late String _subjectName;
  int? _departmentId;
  late double _requiredPercentage;
  late TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _subjectName = widget.subject?.name ?? '';
    _departmentId = widget.subject?.departmentId ?? widget.initialDepartmentId;
    _requiredPercentage = widget.subject?.requiredPercentage.toDouble() ?? 75.0;
    _nameController = TextEditingController(text: _subjectName);
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      final provider = Provider.of<SubjectProvider>(context, listen: false);
      if (widget.subject == null) {
        // Add new subject
        final newSubject = Subject(
          name: _subjectName,
          departmentId: _departmentId!,
          requiredPercentage: _requiredPercentage.round(),
        );
        provider.addSubject(newSubject);
      } else {
        // Edit existing subject
        final updatedSubject = widget.subject!;
        updatedSubject.name = _subjectName;
        updatedSubject.departmentId = _departmentId!;
        updatedSubject.requiredPercentage = _requiredPercentage.round();
        provider.updateSubject(updatedSubject);
      }
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.subject != null;
    final departments = context.watch<TeacherProvider>().departments;
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isEditing ? 'Edit Subject' : 'Add New Subject',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Subject Name',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a subject name.';
                  }
                  return null;
                },
                onSaved: (value) => _subjectName = value!,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                initialValue: _departmentId,
                decoration: const InputDecoration(
                  labelText: 'Department',
                  border: OutlineInputBorder(),
                ),
                items: departments
                    .map(
                      (Department d) =>
                          DropdownMenuItem(value: d.id, child: Text(d.name)),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _departmentId = value),
                validator: (v) =>
                    v == null ? 'Please select a department' : null,
              ),
              const SizedBox(height: 24),
              Text(
                'Minimum Attendance: ${_requiredPercentage.round()}%',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              Slider(
                value: _requiredPercentage,
                min: 50,
                max: 100,
                divisions: 10,
                label: '${_requiredPercentage.round()}%',
                onChanged: (value) {
                  setState(() {
                    _requiredPercentage = value;
                  });
                },
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _submit,
                  child: Text(isEditing ? 'Save Changes' : 'Add Subject'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
