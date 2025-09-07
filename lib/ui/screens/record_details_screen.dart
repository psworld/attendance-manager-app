import 'package:attendance_manager_app/models/department.dart';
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

  late AttendanceRecord _originalRecord;
  late AttendanceRecord _editedRecord;

  late TextEditingController _objectiveController;
  late TextEditingController _remarkController;
  late TextEditingController _classCountController;

  int? _selectedDepartmentId;

  @override
  void initState() {
    super.initState();
    _originalRecord = widget.record;
    _editedRecord = _originalRecord.copyWith();
    _initializeState();
  }

  void _initializeState() {
    _objectiveController = TextEditingController(text: _editedRecord.objective);
    _remarkController = TextEditingController(text: _editedRecord.remark);
    _classCountController = TextEditingController(text: _editedRecord.classCount.toString());

    final subjectProvider = context.read<SubjectProvider>();
    try {
      final subject = subjectProvider.subjects.firstWhere((s) => s.id == _editedRecord.subjectId);
      _selectedDepartmentId = subject.departmentId;
    } catch (e) {
      // Subject may have been deleted
    }
  }

  @override
  void dispose() {
    _objectiveController.dispose();
    _remarkController.dispose();
    _classCountController.dispose();
    super.dispose();
  }

  void _toggleEditMode() {
    setState(() {
      _isEditing = !_isEditing;
      // If cancelling, revert changes
      if (!_isEditing) {
        _editedRecord = _originalRecord.copyWith();
        _initializeState();
      }
    });
  }

  Future<void> _saveChanges() async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      final subjectProvider = context.read<SubjectProvider>();

      await subjectProvider.updateRecord(_originalRecord, _editedRecord);

      setState(() {
        _originalRecord = _editedRecord.copyWith();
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
        content: const Text('This will update your attendance percentage. Are you sure?'),
        actions: [
          TextButton(child: const Text('Cancel'), onPressed: () => navigator.pop(false)),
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
      initialDate: _editedRecord.timestamp,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_editedRecord.timestamp),
    );
    if (time == null) return;

    setState(() {
      _editedRecord = _editedRecord.copyWith(
        timestamp: DateTime(date.year, date.month, date.day, time.hour, time.minute),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final subjectProvider = context.watch<SubjectProvider>();
    final teacherProvider = context.watch<TeacherProvider>();

    final Subject subject;
    try {
      subject = subjectProvider.subjects.firstWhere((s) => s.id == _originalRecord.subjectId);
    } catch (e) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Error: Subject not found. It may have been deleted.')),
      );
    }

    final Teacher? teacher = _originalRecord.teacherId != null
        ? teacherProvider.getTeacherById(_originalRecord.teacherId!)
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Record' : 'Record Details'),
        actions: _isEditing
            ? [
                IconButton(
                  icon: const Icon(Icons.cancel_outlined),
                  tooltip: 'Cancel',
                  onPressed: _toggleEditMode,
                ),
                IconButton(
                  icon: const Icon(Icons.save_alt_outlined),
                  tooltip: 'Save',
                  onPressed: _saveChanges,
                ),
              ]
            : [
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: 'Edit',
                  onPressed: _toggleEditMode,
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
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            _buildHeader(context, subject),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    _buildStatusRow(context),
                    _buildDateTimeRow(context),
                    _buildTeacherRow(context, teacherProvider, subject.departmentId),
                    _buildModalityRow(context, teacherProvider.modalitySuggestions),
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
    );
  }

  Widget _buildHeader(BuildContext context, Subject subject) {
    final isAttended = _editedRecord.status == AttendanceStatus.attended;
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Icon(
          isAttended ? Icons.check_circle : Icons.cancel,
          color: isAttended ? Colors.green : Colors.red,
          size: 40,
        ),
        title: Text(subject.name, style: Theme.of(context).textTheme.headlineSmall),
        subtitle: Text(
          'Recorded on ${DateFormat.yMMMEd().format(_originalRecord.timestamp)}',
        ),
      ),
    );
  }

  Widget _buildStatusRow(BuildContext context) {
    if (!_isEditing) {
      return _InfoRow(
        icon: Icons.check_circle_outline,
        label: 'Status',
        value: _editedRecord.status.name[0].toUpperCase() + _editedRecord.status.name.substring(1),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: DropdownButtonFormField<AttendanceStatus>(
        value: _editedRecord.status,
        decoration: const InputDecoration(labelText: 'Status', border: OutlineInputBorder()),
        items: AttendanceStatus.values
            .map((status) => DropdownMenuItem(
                  value: status,
                  child: Text(status.name[0].toUpperCase() + status.name.substring(1)),
                ))
            .toList(),
        onChanged: (value) {
          if (value != null) {
            setState(() => _editedRecord = _editedRecord.copyWith(status: value));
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
        value: DateFormat.jm().format(_editedRecord.timestamp),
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
        subtitle: Text(DateFormat.yMMMEd().add_jm().format(_editedRecord.timestamp)),
        onTap: _selectDateTime,
      ),
    );
  }

  Widget _buildTeacherRow(BuildContext context, TeacherProvider teacherProvider, int subjectDeptId) {
    if (!_isEditing) {
      final teacher = _editedRecord.teacherId != null ? teacherProvider.getTeacherById(_editedRecord.teacherId!) : null;
      return _InfoRow(
        icon: Icons.person_outline,
        label: 'Teacher',
        value: teacher?.name ?? 'N/A',
      );
    }

    final departments = teacherProvider.departments;
    // Ensure the selected department is valid, otherwise default to the subject's department.
    if (_selectedDepartmentId == null || !departments.any((d) => d.id == _selectedDepartmentId)) {
      _selectedDepartmentId = subjectDeptId;
    }
    final filteredTeachers = teacherProvider.teachers.where((t) => t.departmentId == _selectedDepartmentId).toList();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        children: [
          DropdownButtonFormField<int?>(
            value: _selectedDepartmentId,
            decoration: const InputDecoration(labelText: 'Department', border: OutlineInputBorder()),
            items: departments.map((Department d) => DropdownMenuItem(value: d.id, child: Text(d.name))).toList(),
            onChanged: (value) {
              setState(() {
                _selectedDepartmentId = value;
                _editedRecord = _editedRecord.copyWith(teacherId: null); // Reset teacher on department change
              });
            },
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<int?>(
            value: _editedRecord.teacherId,
            decoration: const InputDecoration(labelText: 'Teacher', border: OutlineInputBorder()),
            items: filteredTeachers.map((Teacher t) => DropdownMenuItem(value: t.id, child: Text(t.name))).toList(),
            onChanged: (value) => setState(() => _editedRecord = _editedRecord.copyWith(teacherId: value)),
          ),
        ],
      ),
    );
  }

  Widget _buildModalityRow(BuildContext context, List<String> suggestions) {
    if (!_isEditing) {
      return _InfoRow(
        icon: Icons.school_outlined,
        label: 'Modality',
        value: _editedRecord.modality ?? 'N/A',
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Autocomplete<String>(
        initialValue: TextEditingValue(text: _editedRecord.modality ?? ''),
        optionsBuilder: (TextEditingValue textEditingValue) {
          if (textEditingValue.text == '') {
            return const Iterable<String>.empty();
          }
          return suggestions.where((String option) {
            return option.toLowerCase().contains(textEditingValue.text.toLowerCase());
          });
        },
        onSelected: (String selection) {
          setState(() => _editedRecord = _editedRecord.copyWith(modality: selection));
        },
        fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
          return TextFormField(
            controller: controller,
            focusNode: focusNode,
            decoration: const InputDecoration(labelText: 'Modality', border: OutlineInputBorder()),
            onChanged: (value) => _editedRecord = _editedRecord.copyWith(modality: value),
            onSaved: (value) => _editedRecord = _editedRecord.copyWith(modality: value?.trim()),
          );
        },
      ),
    );
  }

  Widget _buildClassCountRow(BuildContext context) {
    if (!_isEditing) {
      return _InfoRow(
        icon: Icons.format_list_numbered,
        label: 'Class Count',
        value: _editedRecord.classCount.toString(),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextFormField(
        controller: _classCountController,
        decoration: const InputDecoration(labelText: 'Class Count', border: OutlineInputBorder()),
        keyboardType: TextInputType.number,
        validator: (v) => (v == null || v.isEmpty || (int.tryParse(v) ?? 0) <= 0) ? 'Must be > 0' : null,
        onSaved: (value) => _editedRecord = _editedRecord.copyWith(classCount: int.tryParse(value ?? '1') ?? 1),
      ),
    );
  }

  Widget _buildObjectiveRow(BuildContext context) {
    if (!_isEditing) {
      return _InfoRow(
        icon: Icons.track_changes_outlined,
        label: 'Objective',
        value: _editedRecord.objective ?? 'N/A',
        isBlock: true,
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextFormField(
        controller: _objectiveController,
        decoration: const InputDecoration(labelText: 'Objective', border: OutlineInputBorder()),
        textCapitalization: TextCapitalization.sentences,
        onSaved: (value) => _editedRecord = _editedRecord.copyWith(objective: value?.trim()),
      ),
    );
  }

  Widget _buildRemarkRow(BuildContext context) {
    if (!_isEditing) {
      return _InfoRow(
        icon: Icons.notes_outlined,
        label: 'Note',
        value: _editedRecord.remark ?? 'N/A',
        isBlock: true,
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextFormField(
        controller: _remarkController,
        decoration: const InputDecoration(labelText: 'Note', border: OutlineInputBorder(), alignLabelWithHint: true),
        textCapitalization: TextCapitalization.sentences,
        maxLines: 5,
        minLines: 3,
        onSaved: (value) => _editedRecord = _editedRecord.copyWith(remark: value?.trim()),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isBlock;

  const _InfoRow({required this.icon, required this.label, required this.value, this.isBlock = false});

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
