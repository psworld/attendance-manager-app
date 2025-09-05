import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/attendance_record.dart';
import '../../models/subject.dart';
import '../../providers/subject_provider.dart';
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

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<SubjectProvider>(context, listen: false);
    final percentage = subject.currentPercentage;
    final requiredPercentage = subject.requiredPercentage.toDouble();
    final statusColor = _getPercentageColor(percentage, requiredPercentage);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      elevation: 2,
      child: InkWell(
        onTap: () {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            builder: (_) => AddEditSubjectDialog(subject: subject),
          );
        },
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
                  backgroundColor: statusColor.withOpacity(0.2),
                  valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              RecordBrowserScreen(subject: subject),
                        ),
                      );
                    },
                    icon: const Icon(CupertinoIcons.list_bullet, size: 16),
                    label: const Text('History'),
                  ),
                  const Spacer(),
                  IconButton.filled(
                    onPressed: () => provider.markAttendance(
                        subject.id!, AttendanceStatus.missed),
                    icon: const Icon(Icons.close),
                    tooltip: 'Mark as Missed/Bunked',
                    style: IconButton.styleFrom(
                      backgroundColor:
                          Theme.of(context).colorScheme.errorContainer,
                      foregroundColor:
                          Theme.of(context).colorScheme.onErrorContainer,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: () => provider.markAttendance(
                        subject.id!, AttendanceStatus.attended),
                    icon: const Icon(Icons.add),
                    tooltip: 'Mark as Attended',
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.green.shade100,
                      foregroundColor: Colors.green.shade900,
                    ),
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
