import 'package:attendance_manager_app/models/department.dart';
import 'package:attendance_manager_app/models/schedule_exception.dart';
import 'package:attendance_manager_app/models/subject.dart';
import 'package:attendance_manager_app/models/teacher.dart';
import 'package:attendance_manager_app/models/timetable_entry.dart';
import 'package:attendance_manager_app/providers/planner_provider.dart';
import 'package:attendance_manager_app/providers/subject_provider.dart';
import 'package:attendance_manager_app/providers/teacher_provider.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

enum ScheduleType { recurring, oneOff }

class AddEditScheduleDialog extends StatefulWidget {
  final TimetableEntry? timetableEntry;
  final int? scheduleId; // Required to know which schedule to add to

  const AddEditScheduleDialog({
    super.key,
    this.timetableEntry,
    this.scheduleId,
  });

  @override
  State<AddEditScheduleDialog> createState() => _AddEditScheduleDialogState();
}

class _AddEditScheduleDialogState extends State<AddEditScheduleDialog> {
  final _formKey = GlobalKey<FormState>();
  ScheduleType _scheduleType = ScheduleType.recurring;

  // Form fields
  int? _selectedDepartmentId;
  int? _selectedSubjectId;
  int _dayOfWeek = 1;
  DateTime _oneOffDate = DateTime.now();
  TimeOfDay _startTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 10, minute: 0);
  int? _selectedTeacherId;
  String? _selectedModality;

  @override
  void initState() {
    super.initState();
    // If editing, pre-fill the form fields
    if (widget.timetableEntry != null) {
      final entry = widget.timetableEntry!;
      _scheduleType = ScheduleType.recurring;

      _selectedSubjectId = entry.subjectId;
      _dayOfWeek = entry.dayOfWeek;
      _startTime = TimeOfDay(
        hour: int.parse(entry.startTime.split(':')[0]),
        minute: int.parse(entry.startTime.split(':')[1]),
      );
      _endTime = TimeOfDay(
        hour: int.parse(entry.endTime.split(':')[0]),
        minute: int.parse(entry.endTime.split(':')[1]),
      );
      _selectedTeacherId = entry.teacherId;
      _selectedModality = entry.modality;

      // Pre-fill department based on subject
      final subjectProvider = context.read<SubjectProvider>();
      final teacherProvider = context.read<TeacherProvider>();
      try {
        final subject = subjectProvider.subjects.firstWhere(
          (s) => s.id == entry.subjectId,
        );
        _selectedDepartmentId = subject.departmentId;

        // Defensive check for teacher ID validity
        if (_selectedTeacherId != null) {
          final teachersInDept = teacherProvider.teachers.where(
            (t) => t.departmentId == _selectedDepartmentId,
          );
          if (!teachersInDept.any((t) => t.id == _selectedTeacherId)) {
            _selectedTeacherId = null;
          }
        }
      } catch (e) {
        // Subject might not exist, handle gracefully
      }
    }
  }

  Future<void> _selectTime(BuildContext context, bool isStartTime) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: isStartTime ? _startTime : _endTime,
    );
    if (picked != null) {
      setState(() {
        if (isStartTime) {
          _startTime = picked;
        } else {
          _endTime = picked;
        }
      });
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _oneOffDate,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && picked != _oneOffDate) {
      setState(() {
        _oneOffDate = picked;
      });
    }
  }

  void _submit() {
    if (widget.scheduleId == null && widget.timetableEntry == null) {
      // This should not happen if the UI is correct
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error: No active schedule selected.')),
      );
      return;
    }

    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      final planner = context.read<PlannerProvider>();
      final navigator = Navigator.of(context);

      final startTimeStr =
          '${_startTime.hour.toString().padLeft(2, '0')}:${_startTime.minute.toString().padLeft(2, '0')}';
      final endTimeStr =
          '${_endTime.hour.toString().padLeft(2, '0')}:${_endTime.minute.toString().padLeft(2, '0')}';

      if (_scheduleType == ScheduleType.recurring) {
        final entry = TimetableEntry(
          id: widget.timetableEntry?.id,
          subjectId: _selectedSubjectId!,
          dayOfWeek: _dayOfWeek,
          startTime: startTimeStr,
          endTime: endTimeStr,
          teacherId: _selectedTeacherId,
          modality: _selectedModality,
          scheduleId: widget.timetableEntry?.scheduleId ?? widget.scheduleId!,
        );
        if (entry.id == null) {
          planner.addTimetableEntry(entry);
        } else {
          planner.updateTimetableEntry(entry);
        }
      } else {
        final exception = ScheduleException(
          status: ExceptionStatus.added,
          date: _oneOffDate,
          subjectId: _selectedSubjectId!,
          startTime: startTimeStr,
          endTime: endTimeStr,
          teacherId: _selectedTeacherId,
          modality: _selectedModality,
          scheduleId: widget.scheduleId!,
        );
        planner.addScheduleException(exception);
      }
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final subjects = context.watch<SubjectProvider>().subjects;
    final teachers = context.watch<TeacherProvider>().teachers;
    final departments = context.watch<TeacherProvider>().departments;
    final modalitySuggestions = context
        .watch<TeacherProvider>()
        .modalitySuggestions;
    final isEditing = widget.timetableEntry != null;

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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isEditing ? 'Edit Schedule' : 'Add to Schedule',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  if (isEditing)
                    IconButton(
                      onPressed: () {
                        context.read<PlannerProvider>().deleteTimetableEntry(
                          widget.timetableEntry!.id!,
                        );
                        Navigator.of(context).pop();
                      },
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              if (!isEditing)
                SegmentedButton<ScheduleType>(
                  segments: const [
                    ButtonSegment(
                      value: ScheduleType.recurring,
                      label: Text('Recurring'),
                      icon: Icon(Icons.repeat),
                    ),
                    ButtonSegment(
                      value: ScheduleType.oneOff,
                      label: Text('One-Off'),
                      icon: Icon(Icons.event),
                    ),
                  ],
                  selected: {_scheduleType},
                  onSelectionChanged: (newSelection) {
                    setState(() {
                      _scheduleType = newSelection.first;
                    });
                  },
                ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                initialValue: _selectedDepartmentId,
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
                onChanged: (value) => setState(() {
                  _selectedDepartmentId = value;
                  _selectedSubjectId =
                      null; // Reset subject when department changes
                  _selectedTeacherId =
                      null; // Reset teacher when department changes
                }),
                validator: (v) =>
                    v == null ? 'Please select a department' : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int?>(
                initialValue: _selectedSubjectId,
                decoration: const InputDecoration(
                  labelText: 'Subject',
                  border: OutlineInputBorder(),
                ),
                items: filteredSubjects
                    .map<DropdownMenuItem<int?>>(
                      (s) => DropdownMenuItem(value: s.id, child: Text(s.name)),
                    )
                    .toList(),
                onChanged: (value) =>
                    setState(() => _selectedSubjectId = value),
                validator: (v) => v == null ? 'Please select a subject' : null,
              ),
              const SizedBox(height: 16),
              if (_scheduleType == ScheduleType.recurring)
                DropdownButtonFormField<int>(
                  initialValue: _dayOfWeek,
                  decoration: const InputDecoration(
                    labelText: 'Day of Week',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 1, child: Text('Monday')),
                    DropdownMenuItem(value: 2, child: Text('Tuesday')),
                    DropdownMenuItem(value: 3, child: Text('Wednesday')),
                    DropdownMenuItem(value: 4, child: Text('Thursday')),
                    DropdownMenuItem(value: 5, child: Text('Friday')),
                    DropdownMenuItem(value: 6, child: Text('Saturday')),
                    DropdownMenuItem(value: 7, child: Text('Sunday')),
                  ],
                  onChanged: (value) => setState(() => _dayOfWeek = value!),
                )
              else
                ListTile(
                  title: Text(
                    'Date: ${DateFormat.yMMMEd().format(_oneOffDate)}',
                  ),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () => _selectDate(context),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                    side: BorderSide(color: Colors.grey.shade400),
                  ),
                ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ListTile(
                      title: Text(
                        'Start: ${DateFormat.jm().format(DateTime(2023, 1, 1, _startTime.hour, _startTime.minute))}',
                      ),
                      trailing: const Icon(Icons.access_time),
                      onTap: () => _selectTime(context, true),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                        side: BorderSide(color: Colors.grey.shade400),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ListTile(
                      title: Text(
                        'End: ${DateFormat.jm().format(DateTime(2023, 1, 1, _endTime.hour, _endTime.minute))}',
                      ),
                      trailing: const Icon(Icons.access_time),
                      onTap: () => _selectTime(context, false),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                        side: BorderSide(color: Colors.grey.shade400),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int?>(
                initialValue: _selectedTeacherId,
                decoration: const InputDecoration(
                  labelText: 'Teacher (Optional)',
                  border: OutlineInputBorder(),
                ),
                items: filteredTeachers
                    .map<DropdownMenuItem<int?>>(
                      (t) => DropdownMenuItem(value: t.id, child: Text(t.name)),
                    )
                    .toList(),
                onChanged: (value) =>
                    setState(() => _selectedTeacherId = value),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String?>(
                initialValue: _selectedModality,
                decoration: const InputDecoration(
                  labelText: 'Modality (Optional)',
                  border: OutlineInputBorder(),
                ),
                items: modalitySuggestions
                    .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                    .toList(),
                onChanged: (value) => setState(() => _selectedModality = value),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _submit,
                  child: Text(isEditing ? 'Save Changes' : 'Add to Schedule'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
