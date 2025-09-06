import 'package:attendance_manager_app/models/attendance_record.dart';
import 'package:attendance_manager_app/models/teacher.dart';
import 'package:attendance_manager_app/providers/subject_provider.dart';
import 'package:attendance_manager_app/providers/teacher_provider.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class EditAttendanceRecordDialog extends StatefulWidget {
  final AttendanceRecord record;
  const EditAttendanceRecordDialog({super.key, required this.record});

  @override
  State<EditAttendanceRecordDialog> createState() => _EditAttendanceRecordDialogState();
}

class _EditAttendanceRecordDialogState extends State<EditAttendanceRecordDialog> {
  final _formKey = GlobalKey<FormState>();
  late AttendanceRecord _editedRecord;

  @override
  void initState() {
    super.initState();
    // Create a mutable copy
    _editedRecord = AttendanceRecord.fromMap(widget.record.toMap());
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      context.read<SubjectProvider>().updateRecord(widget.record, _editedRecord);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final subject = context.read<SubjectProvider>().subjects.firstWhere((s) => s.id == _editedRecord.subjectId);
    final teachers = context.read<TeacherProvider>().teachers;

    return AlertDialog(
      title: Text('Edit Record for ${subject.name}'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Recorded on: ${DateFormat.yMMMEd().add_jm().format(_editedRecord.timestamp)}'),
              const SizedBox(height: 16),
              DropdownButtonFormField<AttendanceStatus>(
                initialValue: _editedRecord.status,
                decoration: const InputDecoration(labelText: 'Status', border: OutlineInputBorder()),
                items: const [
                  DropdownMenuItem(value: AttendanceStatus.attended, child: Text('Attended')),
                  DropdownMenuItem(value: AttendanceStatus.missed, child: Text('Missed')),
                ],
                onChanged: (value) => setState(() => _editedRecord.status = value!),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int?>(
                initialValue: _editedRecord.teacherId,
                decoration: const InputDecoration(labelText: 'Teacher', border: OutlineInputBorder()),
                items: teachers.map((Teacher t) => DropdownMenuItem(value: t.id, child: Text(t.name))).toList(),
                onChanged: (value) => setState(() => _editedRecord.teacherId = value),
              ),
              const SizedBox(height: 16),
              TextFormField(
                initialValue: _editedRecord.remark,
                decoration: const InputDecoration(labelText: 'Remark / Note', border: OutlineInputBorder()),
                onSaved: (value) => _editedRecord.remark = value,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Save Changes'),
        ),
      ],
    );
  }
}
