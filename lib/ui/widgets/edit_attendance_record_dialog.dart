import 'package:attendance_manager_app/models/attendance_record.dart';
import 'package:attendance_manager_app/models/department.dart';
import 'package:attendance_manager_app/models/subject.dart';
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
  State<EditAttendanceRecordDialog> createState() =>
      _EditAttendanceRecordDialogState();
}

class _EditAttendanceRecordDialogState
    extends State<EditAttendanceRecordDialog> {
  final _formKey = GlobalKey<FormState>();
  late AttendanceRecord _editedRecord;
  int? _selectedDepartmentId;

  @override
  void initState() {
    super.initState();
    // Create a mutable copy
    _editedRecord = AttendanceRecord.fromMap(widget.record.toMap());

    final subjectProvider = context.read<SubjectProvider>();
    final teacherProvider = context.read<TeacherProvider>();

    try {
      final subject = subjectProvider.subjects.firstWhere(
        (s) => s.id == _editedRecord.subjectId,
      );
      _selectedDepartmentId = subject.departmentId;

      // Defensive check to prevent dropdown crash if teacher is not in the selected department's list
      if (_editedRecord.teacherId != null) {
        final teachersInDept = teacherProvider.teachers.where(
          (t) => t.departmentId == _selectedDepartmentId,
        );
        if (!teachersInDept.any((t) => t.id == _editedRecord.teacherId)) {
          _editedRecord.teacherId = null;
        }
      }
    } catch (e) {
      // Subject might have been deleted, handle gracefully.
    }
  }

  void _submit() async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      final provider = context.read<SubjectProvider>();
      // Use a local variable for the navigator before the async gap.
      final navigator = Navigator.of(context);
      await provider.updateRecord(widget.record, _editedRecord);
      navigator.pop();
    }
  }

  Future<void> _selectDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _editedRecord.timestamp,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (date == null) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_editedRecord.timestamp),
    );
    if (time == null) return;

    setState(() {
      _editedRecord.timestamp = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final subjectProvider = context.watch<SubjectProvider>();
    final teacherProvider = context.watch<TeacherProvider>();
    final modalitySuggestions = teacherProvider.modalitySuggestions;

    Subject? subject;
    try {
      subject = subjectProvider.subjects.firstWhere(
        (s) => s.id == _editedRecord.subjectId,
      );
    } catch (e) {
      // Handle case where subject may have been deleted
      Navigator.of(context).pop();
      return const SizedBox.shrink();
    }

    final filteredTeachers = _selectedDepartmentId == null
        ? <Teacher>[]
        : teacherProvider.teachers
              .where((t) => t.departmentId == _selectedDepartmentId)
              .toList();

    return AlertDialog(
      title: Text('Edit Record for ${subject.name}'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListTile(
                title: Text(
                  DateFormat.yMMMEd().add_jm().format(_editedRecord.timestamp),
                ),
                trailing: const Icon(Icons.calendar_today),
                onTap: _selectDateTime,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                  side: BorderSide(color: Colors.grey.shade400),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<AttendanceStatus>(
                initialValue: _editedRecord.status,
                decoration: const InputDecoration(
                  labelText: 'Status',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: AttendanceStatus.attended,
                    child: Text('Attended'),
                  ),
                  DropdownMenuItem(
                    value: AttendanceStatus.missed,
                    child: Text('Missed'),
                  ),
                ],
                onChanged: (value) =>
                    setState(() => _editedRecord.status = value!),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                initialValue: _selectedDepartmentId,
                decoration: const InputDecoration(
                  labelText: 'Department',
                  border: OutlineInputBorder(),
                ),
                items: teacherProvider.departments
                    .map(
                      (Department d) =>
                          DropdownMenuItem(value: d.id, child: Text(d.name)),
                    )
                    .toList(),
                onChanged: (value) => setState(() {
                  _selectedDepartmentId = value;
                  // If the currently selected teacher is not in the new department, reset it.
                  if (_editedRecord.teacherId != null &&
                      !filteredTeachers.any(
                        (t) => t.id == _editedRecord.teacherId,
                      )) {
                    _editedRecord.teacherId = null;
                  }
                }),
                validator: (v) =>
                    v == null ? 'Please select a department' : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int?>(
                initialValue: _editedRecord.teacherId,
                decoration: const InputDecoration(
                  labelText: 'Teacher',
                  border: OutlineInputBorder(),
                ),
                items: filteredTeachers
                    .map<DropdownMenuItem<int?>>(
                      (t) => DropdownMenuItem(value: t.id, child: Text(t.name)),
                    )
                    .toList(),
                onChanged: (value) =>
                    setState(() => _editedRecord.teacherId = value),
              ),
              const SizedBox(height: 16),
              TextFormField(
                initialValue: _editedRecord.remark,
                decoration: const InputDecoration(
                  labelText: 'Remark / Note',
                  border: OutlineInputBorder(),
                ),
                onSaved: (value) => _editedRecord.remark = value,
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String?>(
                initialValue: _editedRecord.modality,
                decoration: const InputDecoration(
                  labelText: 'Modality',
                  border: OutlineInputBorder(),
                ),
                items: modalitySuggestions
                    .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                    .toList(),
                onChanged: (value) =>
                    setState(() => _editedRecord.modality = value),
              ),
              const SizedBox(height: 16),
              TextFormField(
                initialValue: _editedRecord.classCount.toString(),
                decoration: const InputDecoration(
                  labelText: 'Class Count',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                onSaved: (value) =>
                    _editedRecord.classCount = int.tryParse(value ?? '1') ?? 1,
                validator: (v) {
                  if (v == null || v.isEmpty || (int.tryParse(v) ?? 0) <= 0) {
                    return 'Must be > 0';
                  }
                  return null;
                },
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
        FilledButton(onPressed: _submit, child: const Text('Save Changes')),
      ],
    );
  }
}
