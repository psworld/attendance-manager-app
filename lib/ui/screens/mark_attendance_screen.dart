import 'package:attendance_manager_app/models/scheduled_class_view.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/attendance_record.dart';
import '../../models/subject.dart';
import '../../models/teacher.dart';
import '../../providers/subject_provider.dart';
import '../../providers/teacher_provider.dart';
import '../widgets/add_edit_teacher_dialog.dart';

class MarkAttendanceScreen extends StatefulWidget {
  final Subject subject;
  final AttendanceStatus status;
  final ScheduledClassView? scheduledClass; // Use the full view model

  const MarkAttendanceScreen({
    super.key,
    required this.subject,
    required this.status,
    this.scheduledClass,
  });

  @override
  State<MarkAttendanceScreen> createState() => _MarkAttendanceScreenState();
}

class _MarkAttendanceScreenState extends State<MarkAttendanceScreen> {
  final _remarkController = TextEditingController();
  final _objectiveController = TextEditingController();
  final _teacherController = TextEditingController();
  Teacher? _selectedTeacher;
  String? _selectedModality;
  int _classCount = 1;

  @override
  void initState() {
    super.initState();
    // Pre-fill data from the scheduled class if it exists
    if (widget.scheduledClass != null) {
      _selectedTeacher = widget.scheduledClass!.teacher;
      _selectedModality = widget.scheduledClass!.modality;
    }
  }

  Future<void> _submit() async {
    final subjectProvider = Provider.of<SubjectProvider>(
      context,
      listen: false,
    );

    final newRecord = AttendanceRecord(
      subjectId: widget.subject.id!,
      timestamp: DateTime.now(),
      status: widget.status,
      remark: _remarkController.text.trim(),
      objective: _objectiveController.text.trim(),
      teacherId: _selectedTeacher?.id,
      modality: _selectedModality,
      classCount: _classCount,
      startTime: widget.scheduledClass?.startTime,
      endTime: widget.scheduledClass?.endTime,
    );

    await subjectProvider.markAttendance(newRecord);
    // Pop with a true value to indicate success
    if (mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final teacherProvider = Provider.of<TeacherProvider>(context);
    final isAttended = widget.status == AttendanceStatus.attended;
    final isCanceled = widget.status == AttendanceStatus.canceled;

    String title;
    String buttonText;
    Color buttonColor;
    Color buttonTextColor;

    if (isAttended) {
      title = 'Mark Attended';
      buttonText = 'Confirm Attendance';
      buttonColor = Colors.green.shade700;
      buttonTextColor = Colors.white;
    } else if (isCanceled) {
      title = 'Mark Canceled';
      buttonText = 'Confirm Cancellation';
      buttonColor = Colors.grey.shade700;
      buttonTextColor = Colors.white;
    } else {
      title = 'Mark Missed';
      buttonText = 'Confirm Absence';
      buttonColor = Theme.of(context).colorScheme.error;
      buttonTextColor = Theme.of(context).colorScheme.onError;
    }

    return Scaffold(
      appBar: AppBar(title: Text('$title for ${widget.subject.name}')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Teacher Selection
            Text('Teacher', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Autocomplete<Teacher>(
                    displayStringForOption: (Teacher option) => option.name,
                    optionsBuilder: (TextEditingValue textEditingValue) {
                      if (textEditingValue.text == '') {
                        return const Iterable<Teacher>.empty();
                      }
                      return teacherProvider.teachers.where((Teacher teacher) {
                        return teacher.name.toLowerCase().contains(
                          textEditingValue.text.toLowerCase(),
                        );
                      });
                    },
                    onSelected: (Teacher selection) {
                      setState(() {
                        _selectedTeacher = selection;
                        _teacherController.text = selection.name;
                      });
                    },
                    fieldViewBuilder:
                        (context, controller, focusNode, onFieldSubmitted) {
                          // Use the initialValue from the scheduledClass to set the text
                          if (_selectedTeacher != null) {
                            controller.text = _selectedTeacher!.name;
                          }
                          return TextFormField(
                            controller: controller,
                            focusNode: focusNode,
                            decoration: const InputDecoration(
                              labelText: 'Search for a teacher',
                              border: OutlineInputBorder(),
                            ),
                          );
                        },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.person_add_alt_1),
                  tooltip: 'Add New Teacher',
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (_) => const AddEditTeacherDialog(),
                    );
                  },
                ),
              ],
            ),
            if (_selectedTeacher != null)
              Padding(
                padding: const EdgeInsets.only(top: 8.0, left: 12.0),
                child: Text(
                  'Department: ${_selectedTeacher!.departmentName}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            const SizedBox(height: 24),

            // Modality Selection
            Text('Modality', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _selectedModality,
              decoration: const InputDecoration(
                labelText: 'Select class type',
                border: OutlineInputBorder(),
              ),
              items: teacherProvider.modalitySuggestions
                  .map(
                    (modality) => DropdownMenuItem(
                      value: modality,
                      child: Text(modality),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                setState(() {
                  _selectedModality = value;
                });
              },
            ),
            const SizedBox(height: 24),

            // Class Count
            Text(
              'Number of Classes',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: _classCount > 1
                      ? () => setState(() => _classCount--)
                      : null,
                ),
                Text(
                  '$_classCount class(es)',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () => setState(() => _classCount++),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Objective Input
            Text(
              'Class Objective',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _objectiveController,
              decoration: const InputDecoration(
                labelText: 'e.g., Chapter 5, Mid-term review...',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 24),

            // Remark Input
            Text(
              'Remark / Note',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _remarkController,
              decoration: const InputDecoration(
                labelText: 'Add an optional note...',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 48),
          ],
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _submit,
            style: FilledButton.styleFrom(
              backgroundColor: buttonColor,
              foregroundColor: buttonTextColor,
            ),
            child: Text(buttonText),
          ),
        ),
      ),
    );
  }
}
