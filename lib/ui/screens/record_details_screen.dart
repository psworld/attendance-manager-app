import 'package:attendance_manager_app/models/subject.dart';
import 'package:attendance_manager_app/models/teacher.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/attendance_record.dart';
import '../../providers/subject_provider.dart';
import '../../providers/teacher_provider.dart';

class RecordDetailsScreen extends StatefulWidget {
  final AttendanceRecord record;

  const RecordDetailsScreen({super.key, required this.record});

  @override
  State<RecordDetailsScreen> createState() => _RecordDetailsScreenState();
}

class _RecordDetailsScreenState extends State<RecordDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isEditing = false;

  // Original record to compare against
  late AttendanceRecord _originalRecord;

  // Form state variables
  late DateTime _timestamp;
  late AttendanceStatus _status;
  late int _classCount;
  int? _selectedDepartmentId;
  int? _selectedSubjectId;
  int? _selectedTeacherId;
  String? _modality;

  late TextEditingController _objectiveController;
  late TextEditingController _remarkController;

  @override
  void initState() {
    super.initState();
    _originalRecord = widget.record;
    _initializeFormStateFromRecord();
  }

  void _initializeFormStateFromRecord() {
    // Initialize all state variables from the original record
    _timestamp = _originalRecord.timestamp;
    _status = _originalRecord.status;
    _classCount = _originalRecord.classCount;
    _selectedSubjectId = _originalRecord.subjectId;
    _selectedTeacherId = _originalRecord.teacherId;
    _modality = _originalRecord.modality;

    _objectiveController = TextEditingController(
      text: _originalRecord.objective,
    );
    _remarkController = TextEditingController(text: _originalRecord.remark);

    final subjectProvider = context.read<SubjectProvider>();
    try {
      final subject = subjectProvider.subjects.firstWhere(
        (s) => s.id == _selectedSubjectId,
      );
      _selectedDepartmentId = subject.departmentId;
    } catch (e) {
      // Subject might have been deleted, department will be null
    }
  }

  @override
  void dispose() {
    _objectiveController.dispose();
    _remarkController.dispose();
    super.dispose();
  }

  void _toggleEditMode(bool save) {
    if (save) {
      _saveChanges();
    } else {
      setState(() {
        _isEditing = !_isEditing;
        // If cancelling edit, revert form state to original
        if (!_isEditing) {
          _initializeFormStateFromRecord();
        }
      });
    }
  }

  Future<void> _saveChanges() async {
    if (_formKey.currentState?.validate() ?? false) {
      _formKey.currentState!.save();

      final editedRecord = AttendanceRecord(
        id: _originalRecord.id,
        subjectId: _selectedSubjectId!,
        timestamp: _timestamp,
        status: _status,
        remark: _remarkController.text.trim(),
        teacherId: _selectedTeacherId,
        modality: _modality,
        classCount: _classCount,
        objective: _objectiveController.text.trim(),
        startTime:
            _originalRecord.startTime, // These are not editable in this screen
        endTime: _originalRecord.endTime,
        timetableEntryId: _originalRecord.timetableEntryId,
        scheduleExceptionId: _originalRecord.scheduleExceptionId,
      );

      final subjectProvider = context.read<SubjectProvider>();
      await subjectProvider.updateRecord(_originalRecord, editedRecord);

      setState(() {
        _originalRecord = editedRecord;
        _isEditing = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Record updated successfully.')),
        );
      }
    }
  }

  void _confirmDelete() async {
    final navigator = Navigator.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Record?'),
        content: const Text(
          'This will update your attendance percentage. Are you sure?',
        ),
        actions: [
          TextButton(
            child: const Text('Cancel'),
            onPressed: () => navigator.pop(false),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
            onPressed: () => navigator.pop(true),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<SubjectProvider>().deleteRecord(_originalRecord);
      navigator.pop();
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
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Record' : 'Record Details'),
        actions: _isEditing
            ? null
            : [
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: 'Edit',
                  onPressed: () => _toggleEditMode(false),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  tooltip: 'Delete',
                  onPressed: _confirmDelete,
                ),
              ],
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16.0),
                children: [
                  _buildHeader(context),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          if (_isEditing) _buildSubjectRow(context),
                          _buildStatusRow(context),
                          _buildDateTimeRow(context),
                          _buildTeacherRow(context),
                          _buildModalityRow(context),
                          _buildClassCountRow(context),
                          _buildObjectiveRow(context),
                          _buildRemarkRow(context),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_isEditing)
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => _toggleEditMode(false),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () => _toggleEditMode(true),
                      child: const Text('Save Changes'),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final subjectProvider = context.watch<SubjectProvider>();
    final subjectIdToShow = _isEditing
        ? _selectedSubjectId
        : _originalRecord.subjectId;
    final Subject subject;
    try {
      subject = subjectProvider.subjects.firstWhere(
        (s) => s.id == subjectIdToShow,
      );
    } catch (e) {
      return const Card(child: ListTile(title: Text('Subject Not Found')));
    }

    final isAttended = _status == AttendanceStatus.attended;
    final isCanceled = _status == AttendanceStatus.canceled;
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Icon(
          isAttended
              ? Icons.check_circle
              : isCanceled
              ? Icons.cancel_outlined
              : Icons.cancel,
          color: isAttended
              ? Colors.green
              : isCanceled
              ? Colors.grey
              : Colors.red,
          size: 40,
        ),
        title: Text(
          subject.name,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        subtitle: Text(
          'Recorded on ${DateFormat.yMMMEd().format(_originalRecord.timestamp)}',
        ),
      ),
    );
  }

  Widget _buildSubjectRow(BuildContext context) {
    final subjectProvider = context.read<SubjectProvider>();
    final teacherProvider = context.read<TeacherProvider>();
    final departments = teacherProvider.departments;
    final subjects = subjectProvider.subjects;

    final filteredSubjects = subjects
        .where((s) => s.departmentId == _selectedDepartmentId)
        .toList();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        children: [
          DropdownButtonFormField<int?>(
            initialValue: _selectedDepartmentId,
            decoration: const InputDecoration(
              labelText: 'Department',
              border: OutlineInputBorder(),
            ),
            items: departments
                .map((d) => DropdownMenuItem(value: d.id, child: Text(d.name)))
                .toList(),
            onChanged: (value) {
              setState(() {
                _selectedDepartmentId = value;
                _selectedSubjectId = null;
                _selectedTeacherId = null;
              });
            },
            validator: (v) => v == null ? 'Please select a department' : null,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<int?>(
            initialValue: _selectedSubjectId,
            decoration: const InputDecoration(
              labelText: 'Subject',
              border: OutlineInputBorder(),
            ),
            items: filteredSubjects
                .map((s) => DropdownMenuItem(value: s.id, child: Text(s.name)))
                .toList(),
            onChanged: (value) => setState(() => _selectedSubjectId = value),
            validator: (v) => v == null ? 'Please select a subject' : null,
          ),
        ],
      ),
    );
  }

  Widget _buildStatusRow(BuildContext context) {
    if (!_isEditing) {
      return _InfoRow(
        icon: _originalRecord.status == AttendanceStatus.attended
            ? Icons.check_circle_outline
            : _originalRecord.status == AttendanceStatus.canceled
            ? Icons.cancel_outlined
            : Icons.cancel,
        label: 'Status',
        value:
            _originalRecord.status.name[0].toUpperCase() +
            _originalRecord.status.name.substring(1),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: DropdownButtonFormField<AttendanceStatus>(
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
                  status.name[0].toUpperCase() + status.name.substring(1),
                ),
              ),
            )
            .toList(),
        onChanged: (value) {
          if (value != null) {
            setState(() => _status = value);
          }
        },
      ),
    );
  }

  Widget _buildDateTimeRow(BuildContext context) {
    if (!_isEditing) {
      return _InfoRow(
        icon: Icons.access_time,
        label: 'Time Recorded',
        value: DateFormat.jm().format(_originalRecord.timestamp),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: ListTile(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: Theme.of(context).dividerColor),
        ),
        leading: const Icon(Icons.calendar_today),
        title: const Text('Date & Time'),
        subtitle: Text(DateFormat.yMMMEd().add_jm().format(_timestamp)),
        onTap: _selectDateTime,
      ),
    );
  }

  Widget _buildTeacherRow(BuildContext context) {
    final teacherProvider = context.read<TeacherProvider>();
    if (!_isEditing) {
      final teacher = _originalRecord.teacherId != null
          ? teacherProvider.getTeacherById(_originalRecord.teacherId!)
          : null;
      return _InfoRow(
        icon: Icons.person_outline,
        label: 'Teacher',
        value: teacher?.name ?? 'N/A',
      );
    }

    final filteredTeachers = teacherProvider.teachers
        .where((t) => t.departmentId == _selectedDepartmentId)
        .toList();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: DropdownButtonFormField<int?>(
        initialValue: _selectedTeacherId,
        decoration: const InputDecoration(
          labelText: 'Teacher (Optional)',
          border: OutlineInputBorder(),
        ),
        items: filteredTeachers
            .map(
              (Teacher t) => DropdownMenuItem(value: t.id, child: Text(t.name)),
            )
            .toList(),
        onChanged: (value) => setState(() => _selectedTeacherId = value),
      ),
    );
  }

  Widget _buildModalityRow(BuildContext context) {
    final teacherProvider = context.read<TeacherProvider>();
    if (!_isEditing) {
      return _InfoRow(
        icon: Icons.school_outlined,
        label: 'Modality',
        value: _originalRecord.modality ?? 'N/A',
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: DropdownButtonFormField<String?>(
        initialValue: _modality,
        decoration: const InputDecoration(
          labelText: 'Modality (Optional)',
          border: OutlineInputBorder(),
        ),
        items: teacherProvider.modalitySuggestions
            .map((String m) => DropdownMenuItem(value: m, child: Text(m)))
            .toList(),
        onChanged: (value) => setState(() => _modality = value),
      ),
    );
  }

  Widget _buildClassCountRow(BuildContext context) {
    if (!_isEditing) {
      return _InfoRow(
        icon: Icons.format_list_numbered,
        label: 'Class Count',
        value: _originalRecord.classCount.toString(),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextFormField(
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
        onSaved: (value) => _classCount = int.tryParse(value ?? '1') ?? 1,
      ),
    );
  }

  Widget _buildObjectiveRow(BuildContext context) {
    if (!_isEditing) {
      return _InfoRow(
        icon: Icons.track_changes_outlined,
        label: 'Objective',
        value: _originalRecord.objective ?? 'N/A',
        isBlock: true,
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextFormField(
        controller: _objectiveController,
        decoration: const InputDecoration(
          labelText: 'Objective',
          border: OutlineInputBorder(),
          alignLabelWithHint: true,
        ),
        textCapitalization: TextCapitalization.sentences,
        maxLines: 5,
        minLines: 3,
      ),
    );
  }

  Widget _buildRemarkRow(BuildContext context) {
    if (!_isEditing) {
      return _InfoRow(
        icon: Icons.notes_outlined,
        label: 'Note',
        value: _originalRecord.remark ?? 'N/A',
        isBlock: true,
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextFormField(
        controller: _remarkController,
        decoration: const InputDecoration(
          labelText: 'Note',
          border: OutlineInputBorder(),
          alignLabelWithHint: true,
        ),
        textCapitalization: TextCapitalization.sentences,
        maxLines: 5,
        minLines: 3,
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isBlock;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isBlock = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary, size: 20),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 2),
                Text(value, style: Theme.of(context).textTheme.bodyLarge),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
