import 'package:attendance_manager_app/models/attendance_record.dart';
import 'package:attendance_manager_app/models/scheduled_class_view.dart';
import 'package:attendance_manager_app/models/subject.dart';
import 'package:attendance_manager_app/models/teacher.dart';
import 'package:attendance_manager_app/providers/planner_provider.dart';
import 'package:attendance_manager_app/providers/subject_provider.dart';
import 'package:attendance_manager_app/providers/teacher_provider.dart';
import 'package:attendance_manager_app/ui/widgets/edit_attendance_record_dialog.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Initial load is handled by providers' constructors
      context.read<SubjectProvider>().fetchTodaysRecords();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          final plannerProvider = context.read<PlannerProvider>();
          final subjectProvider = context.read<SubjectProvider>();
          await plannerProvider.loadInitialSchedule();
          await subjectProvider.fetchTodaysRecords();
        },
        child: ListView(
          padding: const EdgeInsets.all(8.0),
          children: const [
            _RecordedTodaySection(),
            SizedBox(height: 16),
            _UpcomingClassesSection(),
          ],
        ),
      ),
    );
  }
}

class _RecordedTodaySection extends StatelessWidget {
  const _RecordedTodaySection();

  @override
  Widget build(BuildContext context) {
    return Consumer<SubjectProvider>(
      builder: (context, subjectProvider, child) {
        final todaysRecords = subjectProvider.todaysRecords;
        final teachers = context.watch<TeacherProvider>().teachers;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Recorded Today', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            if (todaysRecords.isEmpty)
              const Card(child: ListTile(title: Text('No classes recorded yet for today.')))
            else
              ...todaysRecords.map((record) {
                final subject = subjectProvider.subjects.firstWhere((s) => s.id == record.subjectId, orElse: () => Subject(name: 'Unknown', departmentId: -1));
                
                Teacher? teacher;
                if (record.teacherId != null) {
                  try {
                     teacher = teachers.firstWhere((t) => t.id == record.teacherId);
                  } catch(e) {
                    teacher = null;
                  }
                }

                return Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () {
                       showDialog(context: context, builder: (_) => EditAttendanceRecordDialog(record: record));
                    },
                    child: ListTile(
                      leading: Icon(
                        record.status == AttendanceStatus.attended ? Icons.check_circle : Icons.cancel,
                        color: record.status == AttendanceStatus.attended ? Colors.green : Colors.red,
                      ),
                      title: Text(subject.name),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Recorded at ${DateFormat.jm().format(record.timestamp)}'),
                           if (teacher != null) Text('With: ${teacher.name}'),
                           if (record.remark != null && record.remark!.isNotEmpty) Text('Note: ${record.remark}'),
                        ],
                      ),
                      isThreeLine: (teacher != null || (record.remark != null && record.remark!.isNotEmpty)),
                    ),
                  ),
                );
              })
          ],
        );
      },
    );
  }
}

class _UpcomingClassesSection extends StatelessWidget {
  const _UpcomingClassesSection();

  @override
  Widget build(BuildContext context) {
    final planner = context.watch<PlannerProvider>();
    final upcoming = planner.upcomingClasses;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Upcoming', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        if (upcoming.isEmpty && !planner.isLoading)
          const Card(child: ListTile(title: Text('No upcoming classes found.'))),
        ...upcoming.map((scheduledClass) => _UpcomingClassCard(scheduledClass: scheduledClass)),
        if (planner.isLoading)
          const Center(child: Padding(padding: EdgeInsets.all(16.0), child: CircularProgressIndicator()))
        else
          Center(
            child: TextButton.icon(
              onPressed: () => planner.loadNextDays(1),
              icon: const Icon(Icons.arrow_downward),
              label: const Text('Load Next Day'),
            ),
          ),
      ],
    );
  }
}

class _UpcomingClassCard extends StatelessWidget {
  final ScheduledClassView scheduledClass;
  const _UpcomingClassCard({required this.scheduledClass});

  void _markAttendance(BuildContext context, AttendanceStatus status, {String? remark}) async {
    final subjectProvider = context.read<SubjectProvider>();
    final plannerProvider = context.read<PlannerProvider>();

    final record = AttendanceRecord(
      subjectId: scheduledClass.subject.id!,
      timestamp: DateTime.now(),
      status: status,
      remark: remark,
      teacherId: scheduledClass.teacher?.id,
      modality: 'Scheduled',
    );
    await subjectProvider.markAttendance(record);
    await plannerProvider.loadInitialSchedule();
  }

  void _showMarkingDialog(BuildContext context, AttendanceStatus status) async {
    final remarkController = TextEditingController();

    final bool? confirmed = await showDialog(
        context: context,
        builder: (context) => AlertDialog(
              title: Text('Mark as ${status.name}'),
              content: TextField(
                controller: remarkController,
                decoration: const InputDecoration(labelText: 'Add an optional remark...'),
                textCapitalization: TextCapitalization.sentences,
              ),
              actions: [
                TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
                FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Confirm')),
              ],
            ));

    if (confirmed == true && context.mounted) {
      _markAttendance(context, status, remark: remarkController.text.trim());
    }
  }

  void _showDetailsDialog(BuildContext context) {
    // TODO: Implement details/options dialog
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Details view coming soon!')));
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final classDate = scheduledClass.date;
    bool isPast = classDate.isBefore(DateTime(now.year, now.month, now.day));

    return Card(
      clipBehavior: Clip.antiAlias,
      color: isPast ? Colors.grey.shade300 : null,
      child: InkWell(
        onTap: () => _showDetailsDialog(context),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(DateFormat.yMMMEd().format(scheduledClass.date),
                  style: Theme.of(context).textTheme.titleSmall),
              const Divider(),
              Text(scheduledClass.subject.name, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                  '${DateFormat.jm().format(DateTime.parse("2022-01-01 ${scheduledClass.startTime}"))} - ${DateFormat.jm().format(DateTime.parse("2022-01-01 ${scheduledClass.endTime}"))}'),
              if (scheduledClass.teacher != null) Text('Teacher: ${scheduledClass.teacher!.name}'),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  FilledButton.icon(
                    onPressed: () => _markAttendance(context, AttendanceStatus.missed),
                    onLongPress: () => _showMarkingDialog(context, AttendanceStatus.missed),
                    icon: const Icon(Icons.close),
                    label: const Text('Missed'),
                    style:
                        FilledButton.styleFrom(backgroundColor: Colors.red.shade700, foregroundColor: Colors.white),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: () => _markAttendance(context, AttendanceStatus.attended),
                    onLongPress: () => _showMarkingDialog(context, AttendanceStatus.attended),
                    icon: const Icon(Icons.check),
                    label: const Text('Attended'),
                    style: FilledButton.styleFrom(
                        backgroundColor: Colors.green.shade700, foregroundColor: Colors.white),
                  ),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}
