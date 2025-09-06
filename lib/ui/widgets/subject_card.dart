import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/attendance_record.dart';
import '../../models/subject.dart';
import '../../providers/subject_provider.dart';
import '../screens/mark_attendance_screen.dart';
import '../screens/record_browser_screen.dart';
import 'add_edit_subject_dialog.dart';

class SubjectCard extends StatelessWidget {
  final Subject subject;

  const SubjectCard({super.key, required this.subject});

  Color _getPercentageColor(double percentage, double requiredPercentage) {
    if (percentage >= requiredPercentage) {
      return Colors.green;
    } else if (percentage >= requiredPercentage - 5) {
      return Colors.orange;
    } else {
      return Colors.red;
    }
  }

  void _navigateToMarkAttendance(
    BuildContext context,
    AttendanceStatus status,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MarkAttendanceScreen(subject: subject, status: status),
      ),
    );
  }

  void _showEditDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => AddEditSubjectDialog(subject: subject),
    );
  }

  void _confirmDelete(BuildContext context) async {
    final navigator = Navigator.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Subject?'),
        content: Text(
          'Are you sure you want to delete "${subject.name}"? This will also delete all associated records and schedule entries. This action cannot be undone.',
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
      await context.read<SubjectProvider>().deleteSubject(subject.id!);
      if (navigator.canPop()) {
        navigator.pop(); // Close the modal sheet
      }
    }
  }

  void _showActions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) {
        return Wrap(
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Edit Subject'),
              onTap: () {
                Navigator.pop(ctx);
                _showEditDialog(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text(
                'Delete Subject',
                style: TextStyle(color: Colors.red),
              ),
              onTap: () => _confirmDelete(context),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final percentage = subject.currentPercentage;
    final requiredPercentage = subject.requiredPercentage.toDouble();
    final statusColor = _getPercentageColor(percentage, requiredPercentage);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      elevation: 2,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => RecordBrowserScreen(subject: subject),
            ),
          );
        },
        onLongPress: () => _showActions(context),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      subject.name,
                      style: Theme.of(context).textTheme.titleLarge,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '${percentage.toStringAsFixed(1)}%',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${subject.attendedClasses} / ${subject.totalClasses} classes (Min: ${subject.requiredPercentage}%)',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: percentage / 100,
                  minHeight: 8,
                  backgroundColor: statusColor.withAlpha(51),
                  valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  //  TextButton.icon(
                  //   onPressed: () => _showActions(context),
                  //   icon: const Icon(Icons.more_vert),
                  //   label: const Text('Actions'),
                  // ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: () => _navigateToMarkAttendance(
                      context,
                      AttendanceStatus.missed,
                    ),
                    icon: const Icon(Icons.close),
                    label: const Text('Missed'),
                    style: FilledButton.styleFrom(
                      backgroundColor: Theme.of(
                        context,
                      ).colorScheme.errorContainer,
                      foregroundColor: Theme.of(
                        context,
                      ).colorScheme.onErrorContainer,
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: () => _navigateToMarkAttendance(
                      context,
                      AttendanceStatus.attended,
                    ),
                    icon: const Icon(Icons.add),
                    label: const Text('Attended'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
