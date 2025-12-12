import 'package:attendance_manager_app/models/attendance_record.dart';
import 'package:attendance_manager_app/models/department.dart';
import 'package:attendance_manager_app/models/subject.dart';
import 'package:attendance_manager_app/models/teacher.dart';
import 'package:attendance_manager_app/providers/subject_provider.dart';
import 'package:attendance_manager_app/providers/teacher_provider.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class ManualEntryScreen extends StatefulWidget {
  const ManualEntryScreen({super.key});

  @override
  State<ManualEntryScreen> createState() => _ManualEntryScreenState();
}

class _ManualEntryScreenState extends State<ManualEntryScreen> {
  final _formKey = GlobalKey<FormState>();

  // Form state
  DateTime _timestamp = DateTime.now();
  AttendanceStatus _status = AttendanceStatus.attended;
  int? _selectedDepartmentId;
  int? _selectedSubjectId;
  int? _selectedTeacherId;
  String? _modality;
  String? _objective;
  String? _remark;
  int _classCount = 1;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();

      final newRecord = AttendanceRecord(
        subjectId: _selectedSubjectId!,
        timestamp: _timestamp,
        status: _status,
        teacherId: _selectedTeacherId,
        modality: _modality,
        classCount: _classCount,
        objective: _objective,
        remark: _remark,
      );

      final subjectProvider = context.read<SubjectProvider>();
      final navigator = Navigator.of(context);

      await subjectProvider.markAttendance(newRecord);

      if (navigator.canPop()) {
        navigator.pop();
      }
    }
  }

  Future<void> _selectDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _timestamp,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_timestamp),
    );
    if (time == null) return;

    setState(() {
      _timestamp = DateTime(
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
    final teacherProvider = context.watch<TeacherProvider>();
    final subjectProvider = context.watch<SubjectProvider>();

    final departments = teacherProvider.departments;
    final subjects = subjectProvider.subjects;
    final teachers = teacherProvider.teachers;
    final modalitySuggestions = teacherProvider.modalitySuggestions;

    final filteredSubjects = _selectedDepartmentId == null
        ? <Subject>[]
        : subjects
              .where((s) => s.departmentId == _selectedDepartmentId)
              .toList();

    final filteredTeachers = _selectedDepartmentId == null
        ? <Teacher>[]
        : teachers
              .where((t) => t.departmentId == _selectedDepartmentId)
              .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Manual Attendance Entry')),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16.0),
                children: [
                  // Department Dropdown
                  DropdownButtonFormField<int>(
                    initialValue: _selectedDepartmentId,
                    decoration: const InputDecoration(
                      labelText: 'Department',
                      border: OutlineInputBorder(),
                    ),
                    items: departments
                        .map(
                          (Department d) => DropdownMenuItem(
                            value: d.id,
                            child: Text(d.name),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedDepartmentId = value;
                        _selectedSubjectId = null;
                        _selectedTeacherId = null;
                      });
                    },
                    validator: (v) =>
                        v == null ? 'Please select a department' : null,
                  ),
                  const SizedBox(height: 16),

                  // Subject Dropdown
                  DropdownButtonFormField<int>(
                    initialValue: _selectedSubjectId,
                    decoration: const InputDecoration(
                      labelText: 'Subject',
                      border: OutlineInputBorder(),
                    ),
                    items: filteredSubjects
                        .map(
                          (Subject s) => DropdownMenuItem(
                            value: s.id,
                            child: Text(s.name),
                          ),
                        )
                        .toList(),
                    onChanged: (value) =>
                        setState(() => _selectedSubjectId = value),
                    validator: (v) =>
                        v == null ? 'Please select a subject' : null,
                  ),
                  const SizedBox(height: 16),

                  // Status Dropdown
                  DropdownButtonFormField<AttendanceStatus>(
                    initialValue: _status,
                    decoration: const InputDecoration(
                      labelText: 'Status',
                      border: OutlineInputBorder(),
                    ),
                    items: AttendanceStatus.values
                        .map(
                          (status) => DropdownMenuItem(
                            value: status,
                            child: Text(
                              status.name[0].toUpperCase() +
                                  status.name.substring(1),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setState(() => _status = value!),
                  ),
                  const SizedBox(height: 16),

                  // Date & Time Picker
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(color: Theme.of(context).dividerColor),
                    ),
                    leading: const Icon(Icons.calendar_today),
                    title: const Text('Date & Time'),
                    subtitle: Text(
                      DateFormat.yMMMEd().add_jm().format(_timestamp),
                    ),
                    onTap: _selectDateTime,
                  ),
                  const SizedBox(height: 16),

                  // Teacher Dropdown
                  DropdownButtonFormField<int?>(
                    initialValue: _selectedTeacherId,
                    decoration: const InputDecoration(
                      labelText: 'Teacher (Optional)',
                      border: OutlineInputBorder(),
                    ),
                    items: filteredTeachers
                        .map(
                          (Teacher t) => DropdownMenuItem(
                            value: t.id,
                            child: Text(t.name),
                          ),
                        )
                        .toList(),
                    onChanged: (value) =>
                        setState(() => _selectedTeacherId = value),
                  ),
                  const SizedBox(height: 16),

                  // Modality Dropdown
                  DropdownButtonFormField<String?>(
                    initialValue: _modality,
                    decoration: const InputDecoration(
                      labelText: 'Modality (Optional)',
                      border: OutlineInputBorder(),
                    ),
                    items: modalitySuggestions
                        .map(
                          (String m) =>
                              DropdownMenuItem(value: m, child: Text(m)),
                        )
                        .toList(),
                    onChanged: (value) => setState(() => _modality = value),
                  ),
                  const SizedBox(height: 16),

                  // Class Count
                  TextFormField(
                    initialValue: _classCount.toString(),
                    decoration: const InputDecoration(
                      labelText: 'Class Count',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (v) =>
                        (v == null || v.isEmpty || (int.tryParse(v) ?? 0) <= 0)
                        ? 'Must be > 0'
                        : null,
                    onSaved: (value) =>
                        _classCount = int.tryParse(value ?? '1') ?? 1,
                  ),
                  const SizedBox(height: 16),

                  // Objective
                  TextFormField(
                    decoration: const InputDecoration(
                      labelText: 'Objective (Optional)',
                      border: OutlineInputBorder(),
                      alignLabelWithHint: true,
                    ),
                    textCapitalization: TextCapitalization.sentences,
                    maxLines: 5,
                    minLines: 3,
                    onSaved: (value) => _objective = value?.trim(),
                  ),
                  const SizedBox(height: 16),

                  // Remark/Note
                  TextFormField(
                    decoration: const InputDecoration(
                      labelText: 'Note (Optional)',
                      border: OutlineInputBorder(),
                      alignLabelWithHint: true,
                    ),
                    textCapitalization: TextCapitalization.sentences,
                    maxLines: 5,
                    minLines: 3,
                    onSaved: (value) => _remark = value?.trim(),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _submitForm,
                    child: const Text('Save Record'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
