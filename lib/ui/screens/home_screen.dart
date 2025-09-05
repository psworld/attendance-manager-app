import 'package:attendance_manager_app/models/attendance_record.dart';
import 'package:attendance_manager_app/models/scheduled_class_view.dart';
import 'package:attendance_manager_app/models/subject.dart';
import 'package:attendance_manager_app/providers/planner_provider.dart';
import 'package:attendance_manager_app/providers/subject_provider.dart';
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
          await context.read<PlannerProvider>().loadInitialSchedule();
          await context.read<SubjectProvider>().fetchSubjects(); // Also refreshes today's records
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
        // This is an inefficient way to get today's records. A dedicated method is better.
        // For now, we filter all records.
        final today = DateTime.now();
        final todaysRecords = subjectProvider.allRecords.where((rec) {
          return rec.timestamp.year == today.year &&
              rec.timestamp.month == today.month &&
              rec.timestamp.day == today.day;
        }).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Recorded Today', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            if (todaysRecords.isEmpty)
              const Text('No classes recorded yet for today.')
            else
              ...todaysRecords.map((record) {
                 final subject = subjectProvider.subjects.firstWhere((s) => s.id == record.subjectId, orElse: () => Subject(name: 'Unknown'));
                return Card(
                  child: ListTile(
                    leading: Icon(
                      record.status == AttendanceStatus.attended
                          ? Icons.check_circle
                          : Icons.cancel,
                      color: record.status == AttendanceStatus.attended
                          ? Colors.green
                          : Colors.red,
                    ),
                    title: Text(subject.name),
                    subtitle: Text('Recorded at ${DateFormat.jm().format(record.timestamp)}'),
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
          const Text('No upcoming classes found.'),
        ...upcoming.map((scheduledClass) =>
            _UpcomingClassCard(scheduledClass: scheduledClass)),
        if (planner.isLoading)
          const Center(child: Padding(
            padding: EdgeInsets.all(16.0),
            child: CircularProgressIndicator(),
          ))
        else
          Center(
            child: TextButton.icon(
              onPressed: () => planner.loadNextDay(),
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

  @override
  Widget build(BuildContext context) {
    final subjectProvider = context.read<SubjectProvider>();
    final plannerProvider = context.read<PlannerProvider>();
    final now = DateTime.now();
    final classDateTime = DateTime(scheduledClass.date.year, scheduledClass.date.month, scheduledClass.date.day);

    bool isPast = classDateTime.isBefore(DateTime(now.year, now.month, now.day));

    return Card(
      color: isPast ? Colors.grey.shade300 : null,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(DateFormat.yMMMEd().format(scheduledClass.date), style: Theme.of(context).textTheme.titleSmall),
            const Divider(),
            Text(scheduledClass.subject.name, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text('${scheduledClass.startTime} - ${scheduledClass.endTime}'),
            if(scheduledClass.teacher != null) Text('Teacher: ${scheduledClass.teacher!.name}'),
            if(scheduledClass.location != null) Text('Location: ${scheduledClass.location}'),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                FilledButton.icon(
                  onPressed: () {
                    final record = AttendanceRecord(subjectId: scheduledClass.subject.id!, timestamp: DateTime.now(), status: AttendanceStatus.missed);
                    subjectProvider.markAttendance(record).then((_) => plannerProvider.loadInitialSchedule());
                  },
                  icon: const Icon(Icons.close),
                  label: const Text('Missed'),
                   style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700, foregroundColor: Colors.white),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: () {
                    final record = AttendanceRecord(subjectId: scheduledClass.subject.id!, timestamp: DateTime.now(), status: AttendanceStatus.attended);
                    subjectProvider.markAttendance(record).then((_) => plannerProvider.loadInitialSchedule());
                  },
                  icon: const Icon(Icons.check),
                  label: const Text('Attended'),
                  style: FilledButton.styleFrom(backgroundColor: Colors.green.shade700, foregroundColor: Colors.white),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}
