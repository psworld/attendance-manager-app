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
  // Pass an entry to edit it
  final TimetableEntry? timetableEntry;

  const AddEditScheduleDialog({super.key, this.timetableEntry});

  @override
  State<AddEditScheduleDialog> createState() => _AddEditScheduleDialogState();
}

class _AddEditScheduleDialogState extends State<AddEditScheduleDialog> {
  final _formKey = GlobalKey<FormState>();
  ScheduleType _scheduleType = ScheduleType.recurring;

  // Form fields
  int? _selectedSubjectId;
  int _dayOfWeek = 1;
  DateTime _oneOffDate = DateTime.now();
  TimeOfDay _startTime = TimeOfDay.now();
  TimeOfDay _endTime = TimeOfDay(hour: TimeOfDay.now().hour + 1, minute: TimeOfDay.now().minute);
  int? _selectedTeacherId;
  final _locationController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.timetableEntry != null) {
      final entry = widget.timetableEntry!;
      _scheduleType = ScheduleType.recurring;
      _selectedSubjectId = entry.subjectId;
      _dayOfWeek = entry.dayOfWeek;
      _startTime = TimeOfDay(hour: int.parse(entry.startTime.split(':')[0]), minute: int.parse(entry.startTime.split(':')[1]));
      _endTime = TimeOfDay(hour: int.parse(entry.endTime.split(':')[0]), minute: int.parse(entry.endTime.split(':')[1]));
      _selectedTeacherId = entry.teacherId;
      _locationController.text = entry.location ?? '';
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
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && picked != _oneOffDate) {
      setState(() {
        _oneOffDate = picked;
      });
    }
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      final planner = context.read<PlannerProvider>();

      final startTimeStr = '${_startTime.hour.toString().padLeft(2, '0')}:${_startTime.minute.toString().padLeft(2, '0')}';
      final endTimeStr = '${_endTime.hour.toString().padLeft(2, '0')}:${_endTime.minute.toString().padLeft(2, '0')}';

      if (_scheduleType == ScheduleType.recurring) {
        final entry = TimetableEntry(
          id: widget.timetableEntry?.id,
          subjectId: _selectedSubjectId!,
          dayOfWeek: _dayOfWeek,
          startTime: startTimeStr,
          endTime: endTimeStr,
          teacherId: _selectedTeacherId,
          location: _locationController.text.trim(),
        );
        if(entry.id == null) {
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
          location: _locationController.text.trim(),
        );
        planner.addScheduleException(exception);
      }
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final subjects = context.watch<SubjectProvider>().subjects;
    final teachers = context.watch<TeacherProvider>().teachers;
    final isEditing = widget.timetableEntry != null;

    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(isEditing ? 'Edit Schedule' : 'Add to Schedule', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 16),
              if (!isEditing)
                SegmentedButton<ScheduleType>(
                  segments: const [
                    ButtonSegment(value: ScheduleType.recurring, label: Text('Recurring'), icon: Icon(Icons.repeat)),
                    ButtonSegment(value: ScheduleType.oneOff, label: Text('One-Off'), icon: Icon(Icons.event)),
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
                initialValue: _selectedSubjectId,
                decoration: const InputDecoration(labelText: 'Subject', border: OutlineInputBorder()),
                items: subjects.map((Subject s) => DropdownMenuItem(value: s.id, child: Text(s.name))).toList(),
                onChanged: (value) => setState(() => _selectedSubjectId = value),
                validator: (v) => v == null ? 'Please select a subject' : null,
              ),
              const SizedBox(height: 16),
              if (_scheduleType == ScheduleType.recurring)
                DropdownButtonFormField<int>(
                  initialValue: _dayOfWeek,
                  decoration: const InputDecoration(labelText: 'Day of Week', border: OutlineInputBorder()),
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
                  title: Text('Date: ${DateFormat.yMMMEd().format(_oneOffDate)}'),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () => _selectDate(context),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4), side: BorderSide(color: Colors.grey.shade400)),
                ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ListTile(
                      title: Text('Start: ${_startTime.format(context)}'),
                      trailing: const Icon(Icons.access_time),
                      onTap: () => _selectTime(context, true),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4), side: BorderSide(color: Colors.grey.shade400)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ListTile(
                      title: Text('End: ${_endTime.format(context)}'),
                      trailing: const Icon(Icons.access_time),
                      onTap: () => _selectTime(context, false),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4), side: BorderSide(color: Colors.grey.shade400)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int?>(
                 initialValue: _selectedTeacherId,
                decoration: const InputDecoration(labelText: 'Teacher (Optional)', border: OutlineInputBorder()),
                items: teachers.map((Teacher t) => DropdownMenuItem(value: t.id, child: Text(t.name))).toList(),
                onChanged: (value) => setState(() => _selectedTeacherId = value),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _locationController,
                decoration: const InputDecoration(labelText: 'Location (Optional)', border: OutlineInputBorder()),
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
