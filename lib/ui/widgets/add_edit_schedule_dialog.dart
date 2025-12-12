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
  Set<int> _selectedDays = {1}; // Changed to Set for multiple selection
  DateTime _oneOffDate = DateTime.now();
  TimeOfDay _startTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 10, minute: 0);
  int? _selectedTeacherId;
  String? _selectedModality;
  int _classCount = 1;

  @override
  void initState() {
    super.initState();
    // If editing, pre-fill the form fields
    if (widget.timetableEntry != null) {
      final entry = widget.timetableEntry!;
      _scheduleType = ScheduleType.recurring;

      _selectedSubjectId = entry.subjectId;
      _selectedDays = {entry.dayOfWeek};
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
      _classCount = entry.classCount;

      // Pre-fill department based on subject
      final subjectProvider = context.read<SubjectProvider>();
      final teacherProvider = context.read<TeacherProvider>();
      final plannerProvider = context.read<PlannerProvider>();

      // Load linked days if part of a group
      if (entry.groupId != null) {
        plannerProvider.getSiblingEntries(entry.groupId!).then((siblings) {
          if (mounted) {
            setState(() {
              _selectedDays = siblings.map((e) => e.dayOfWeek).toSet();
              // Ensure current day is included (it should be)
              _selectedDays.add(entry.dayOfWeek);
            });
          }
        });
      }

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

  String _generateGroupId() {
    // Simple unique ID generator using timestamp and random suffix
    final now = DateTime.now().millisecondsSinceEpoch;
    final random = (now % 10000) + 1;
    return 'group_${now}_$random';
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

  Future<void> _submit() async {
    if (widget.scheduleId == null && widget.timetableEntry == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error: No active schedule selected.')),
      );
      return;
    }

    if (_formKey.currentState!.validate()) {
      if (_scheduleType == ScheduleType.recurring && _selectedDays.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select at least one day.')),
        );
        return;
      }

      _formKey.currentState!.save();
      final planner = context.read<PlannerProvider>();
      final navigator = Navigator.of(context);

      final startTimeStr =
          '${_startTime.hour.toString().padLeft(2, '0')}:${_startTime.minute.toString().padLeft(2, '0')}';
      final endTimeStr =
          '${_endTime.hour.toString().padLeft(2, '0')}:${_endTime.minute.toString().padLeft(2, '0')}';

      if (_scheduleType == ScheduleType.recurring) {
        // 1. EDITING existing entry
        if (widget.timetableEntry != null) {
          final currentEntry = widget.timetableEntry!;

          if (currentEntry.groupId != null) {
            // Case A: Entry is already part of a group -> Update Group
            final templateEntry = TimetableEntry(
              subjectId: _selectedSubjectId!,
              dayOfWeek: 0, // Placeholder
              startTime: startTimeStr,
              endTime: endTimeStr,
              teacherId: _selectedTeacherId,
              modality: _selectedModality,
              scheduleId: currentEntry.scheduleId,
              classCount: _classCount,
            );
            await planner.updateGroupedTimetableEntries(
              currentEntry.groupId!,
              templateEntry,
              _selectedDays,
            );
          } else {
            // Case B: Entry has NO group (legacy or single).
            if (_selectedDays.length > 1) {
              // User selected multiple days -> Create a NEW GROUP
              final groupId = _generateGroupId();

              // Reuse logic: "Update group" effectively handles new days and removing old ones if we pretend they are linked
              // For single entry becoming group, we can just treat it as a new group creation for all selected days,
              // but we must be careful with the ID of the current one.

              // Strategy: Update current entry to add groupId, then use updateGrouped logic.
              await planner.updateTimetableEntry(
                TimetableEntry(
                  id: currentEntry.id,
                  subjectId: currentEntry.subjectId,
                  dayOfWeek: currentEntry.dayOfWeek,
                  startTime: currentEntry.startTime,
                  endTime: currentEntry.endTime,
                  teacherId: currentEntry.teacherId,
                  modality: currentEntry.modality,
                  scheduleId: currentEntry.scheduleId,
                  classCount: currentEntry.classCount,
                  groupId: groupId,
                ),
              );

              final templateEntry = TimetableEntry(
                subjectId: _selectedSubjectId!,
                dayOfWeek: 0, // Placeholder
                startTime: startTimeStr,
                endTime: endTimeStr,
                teacherId: _selectedTeacherId,
                modality: _selectedModality,
                scheduleId: currentEntry.scheduleId,
                classCount: _classCount,
              );
              await planner.updateGroupedTimetableEntries(
                groupId,
                templateEntry,
                _selectedDays,
              );
            } else {
              // Standard single entry update (moves day if changed)
              final entry = TimetableEntry(
                id: currentEntry.id,
                subjectId: _selectedSubjectId!,
                dayOfWeek: _selectedDays.first,
                startTime: startTimeStr,
                endTime: endTimeStr,
                teacherId: _selectedTeacherId,
                modality: _selectedModality,
                scheduleId: currentEntry.scheduleId,
                classCount: _classCount,
                // groupId remains null
              );
              await planner.updateTimetableEntry(entry);
            }
          }
        } else {
          // 2. CREATING new entry/entries
          // Always assign a group ID if multiple days, or even for single day to future-proof linkage
          // Decision: Always assign group ID for recurring entries to create consistent behavior
          final groupId = _generateGroupId();

          for (final day in _selectedDays) {
            final entry = TimetableEntry(
              subjectId: _selectedSubjectId!,
              dayOfWeek: day,
              startTime: startTimeStr,
              endTime: endTimeStr,
              teacherId: _selectedTeacherId,
              modality: _selectedModality,
              scheduleId: widget.scheduleId!,
              classCount: _classCount,
              groupId: groupId,
            );
            await planner.addTimetableEntry(entry);
          }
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
        await planner.addScheduleException(exception);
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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Repeat on:', style: TextStyle(fontSize: 14)),
                    const SizedBox(height: 8),
                    ToggleButtons(
                      isSelected: List.generate(
                        7,
                        (index) => _selectedDays.contains(index + 1),
                      ),
                      onPressed: (index) {
                        setState(() {
                          final day = index + 1;
                          if (_selectedDays.contains(day)) {
                            if (_selectedDays.length > 1) {
                              _selectedDays.remove(day);
                            }
                          } else {
                            _selectedDays.add(day);
                          }
                        });
                      },
                      borderRadius: BorderRadius.circular(8),
                      // Compact constraints for mobile
                      constraints: const BoxConstraints(
                        minWidth: 40,
                        minHeight: 40,
                      ),
                      children: const [
                        Text('M'),
                        Text('T'),
                        Text('W'),
                        Text('T'),
                        Text('F'),
                        Text('S'),
                        Text('S'),
                      ],
                    ),
                  ],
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
              TextFormField(
                initialValue: _classCount.toString(),
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Class Count',
                  border: OutlineInputBorder(),
                  helperText: 'How many classes does this count as?',
                ),
                onSaved: (value) {
                  if (value != null) {
                    _classCount = int.tryParse(value) ?? 1;
                  }
                },
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Required';
                  final n = int.tryParse(value);
                  if (n == null || n < 1) return 'Must be >= 1';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int?>(
                initialValue: _selectedTeacherId,
                decoration: const InputDecoration(
                  labelText: 'Teacher (Optional)',
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('None', style: TextStyle(color: Colors.grey)),
                  ),
                  ...filteredTeachers.map<DropdownMenuItem<int?>>(
                    (t) => DropdownMenuItem(value: t.id, child: Text(t.name)),
                  ),
                ],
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
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('None', style: TextStyle(color: Colors.grey)),
                  ),
                  ...modalitySuggestions.map(
                    (m) => DropdownMenuItem(value: m, child: Text(m)),
                  ),
                ],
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
