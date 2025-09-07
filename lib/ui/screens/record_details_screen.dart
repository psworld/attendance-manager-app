import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/attendance_record.dart';
import '../../models/subject.dart';
import '../../providers/subject_provider.dart';
import '../../providers/teacher_provider.dart';
import '../widgets/edit_attendance_record_dialog.dart';

class RecordDetailsScreen extends StatelessWidget {
  final AttendanceRecord record;

  const RecordDetailsScreen({super.key, required this.record});

  void _showEditDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => EditAttendanceRecordDialog(record: record),
    ).then((_) {
      // Pop details screen if record might have been changed
      Navigator.of(context).pop();
    });
  }

  void _confirmDelete(BuildContext context) async {
    final navigator = Navigator.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Record?'),
        content: const Text(
          'Are you sure you want to delete this record? This will update your attendance percentage.',
        ),
        actions: [
          TextButton(
            child: const Text('Cancel'),
            onPressed: () => Navigator.of(context).pop(false),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await context.read<SubjectProvider>().deleteRecord(record);
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final subjectProvider = context.watch<SubjectProvider>();
    final teacherProvider = context.watch<TeacherProvider>();

    final subject = subjectProvider.subjects.firstWhere(
      (s) => s.id == record.subjectId,
      orElse: () => Subject(name: 'Unknown', departmentId: -1),
    );

    final teacher = record.teacherId != null
        ? teacherProvider.getTeacherById(record.teacherId!)
        : null;

    final isAttended = record.status == AttendanceStatus.attended;

    final hasLectureTime = record.startTime != null &&
        record.startTime!.isNotEmpty &&
        record.endTime != null &&
        record.endTime!.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Record Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _showEditDialog(context),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            onPressed: () => _confirmDelete(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          _DetailCard(
            child: ListTile(
              leading: Icon(
                isAttended ? Icons.check_circle : Icons.cancel,
                color: isAttended ? Colors.green : Colors.red,
                size: 32,
              ),
              title: Text(
                subject.name,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              subtitle: Text(isAttended ? 'Attended' : 'Missed'),
            ),
          ),
          const SizedBox(height: 16),
          _DetailCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DetailRow(
                  icon: Icons.calendar_today,
                  title: 'Date',
                  value: DateFormat.yMMMEd().format(record.timestamp),
                ),
                if (hasLectureTime)
                  _DetailRow(
                    icon: Icons.hourglass_empty_outlined,
                    title: 'Lecture Duration',
                    value: '${record.startTime} - ${record.endTime}',
                  )
                else // fallback to timestamp
                  _DetailRow(
                    icon: Icons.access_time,
                    title: 'Time',
                    value: DateFormat.jm().format(record.timestamp),
                  ),
                if (teacher != null)
                  _DetailRow(
                    icon: Icons.person_outline,
                    title: 'Teacher',
                    value: teacher.name,
                  ),
                if (record.modality != null && record.modality!.isNotEmpty)
                  _DetailRow(
                    icon: Icons.school_outlined,
                    title: 'Modality',
                    value: record.modality!,
                  ),
                _DetailRow(
                  icon: Icons.format_list_numbered,
                  title: 'Class Count',
                  value: record.classCount.toString(),
                ),
              ],
            ),
          ),
          if (record.objective != null && record.objective!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 16.0),
              child: _DetailCard(
                child: _DetailRow(
                  icon: Icons.track_changes_outlined,
                  title: 'Objective',
                  value: record.objective!,
                  isBlock: true,
                ),
              ),
            ),
          if (record.remark != null && record.remark!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 16.0),
              child: _DetailCard(
                child: _DetailRow(
                  icon: Icons.notes_outlined,
                  title: 'Note',
                  value: record.remark!,
                  isBlock: true,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DetailCard extends StatelessWidget {
  final Widget child;
  const _DetailCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(padding: const EdgeInsets.all(16.0), child: child),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final bool isBlock;

  const _DetailRow({
    required this.icon,
    required this.title,
    required this.value,
    this.isBlock = false,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary, size: 20),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.labelLarge),
                const SizedBox(height: 2),
                Text(value, style: textTheme.bodyLarge),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
