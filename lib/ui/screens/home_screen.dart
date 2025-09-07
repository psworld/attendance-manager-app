import 'package:attendance_manager_app/models/attendance_record.dart';
import 'package:attendance_manager_app/models/schedule_exception.dart';
import 'package:attendance_manager_app/models/scheduled_class_view.dart';
import 'package:attendance_manager_app/models/subject.dart';
import 'package:attendance_manager_app/models/teacher.dart';
import 'package:attendance_manager_app/models/user.dart';
import 'package:attendance_manager_app/providers/auth_provider.dart';
import 'package:attendance_manager_app/providers/planner_provider.dart';
import 'package:attendance_manager_app/providers/subject_provider.dart';
import 'package:attendance_manager_app/providers/teacher_provider.dart';
import 'package:attendance_manager_app/ui/screens/manual_entry_screen.dart';
import 'package:attendance_manager_app/ui/screens/management_dashboard_screen.dart';
import 'package:attendance_manager_app/ui/screens/mark_attendance_screen.dart';
import 'package:attendance_manager_app/ui/screens/record_details_screen.dart';
import 'package:attendance_manager_app/ui/widgets/add_edit_schedule_dialog.dart';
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
    // Data is now loaded via ProxyProviders, but we might want to refresh today's records
    // specifically when this screen is shown.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SubjectProvider>().fetchTodaysRecords();
      context.read<PlannerProvider>().loadInitialSchedule();
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => const ManualEntryScreen(),
          ));
        },
        tooltip: 'Manual Entry',
        child: const Icon(Icons.add),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          final plannerProvider = context.read<PlannerProvider>();
          final subjectProvider = context.read<SubjectProvider>();
          await plannerProvider.loadInitialSchedule();
          await subjectProvider.fetchTodaysRecords();
        },
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
             if (user?.role == UserRole.admin)
              Padding(
                padding: const EdgeInsets.only(bottom: 16.0),
                child: Card(
                  color: Theme.of(context).colorScheme.surfaceVariant,
                  child: ListTile(
                    leading: const Icon(Icons.admin_panel_settings_outlined),
                    title: const Text('Management Dashboard'),
                    subtitle: const Text('Manage departments, schedules, etc.'),
                    trailing: const Icon(Icons.arrow_forward_ios),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => MultiProvider(
                            providers: [
                              ChangeNotifierProvider.value(
                                  value: context.read<AuthProvider>()),
                              ChangeNotifierProvider.value(
                                  value: context.read<SubjectProvider>()),
                              ChangeNotifierProvider.value(
                                  value: context.read<TeacherProvider>()),
                              ChangeNotifierProvider.value(
                                  value: context.read<PlannerProvider>()),
                            ],
                            child: const ManagementDashboardScreen(),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            const _RecordedTodaySection(),
            const SizedBox(height: 16),
            const _UpcomingClassesSection(),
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
            Text(
              'Recorded Today',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            if (todaysRecords.isEmpty)
              const Card(
                child: ListTile(
                  title: Text('No classes recorded yet for today.'),
                ),
              )
            else
              Column(
                children: todaysRecords.map((record) {
                  final subject = subjectProvider.subjects.firstWhere(
                    (s) => s.id == record.subjectId,
                    orElse: () => Subject(name: 'Unknown', departmentId: -1),
                  );
                  final teacherName = () {
                    try {
                       final t = teachers.firstWhere((t) => t.id == record.teacherId);
                       return t.name;
                    } catch (e) {
                       return 'N/A';
                    }
                  }();

                  return _RecordedTodayCard(
                    record: record,
                    subject: subject,
                    teacherName: teacherName,
                  );
                }).toList(),
              ),
          ],
        );
      },
    );
  }
}

class _StatusChip extends StatelessWidget {
  final AttendanceStatus status;
  const _StatusChip(this.status);

  @override
  Widget build(BuildContext context) {
    final bool isAttended = status == AttendanceStatus.attended;
    final icon = isAttended ? Icons.check : Icons.close;
    final color = isAttended ? Colors.green.shade700 : Colors.red.shade700;
    final label = isAttended ? 'Attended' : 'Missed';
    return Chip(
      avatar: Icon(icon, size: 18, color: Colors.white),
      label: Text(label, style: const TextStyle(color: Colors.white)),
      backgroundColor: color,
      padding: EdgeInsets.zero,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
    );
  }
}

class _RecordedTodayCard extends StatelessWidget {
  final AttendanceRecord record;
  final Subject subject;
  final String teacherName;

  const _RecordedTodayCard({
    required this.record,
    required this.subject,
    required this.teacherName,
  });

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

    if (confirmed == true && context.mounted) {
      await context.read<SubjectProvider>().deleteRecord(record);
      if (navigator.canPop()) {
        navigator.pop();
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
              title: const Text('Edit'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => RecordDetailsScreen(record: record),
                ));
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text('Delete', style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(ctx);
                _confirmDelete(context);
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => RecordDetailsScreen(record: record),
            ),
          );
        },
        onLongPress: () =>
            _showActions(context), // Added long press for actions
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    record.status == AttendanceStatus.attended
                        ? Icons.check_circle
                        : Icons.cancel,
                    color: record.status == AttendanceStatus.attended
                        ? Colors.green
                        : Colors.red,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      subject.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text('Time: ${DateFormat.jm().format(record.timestamp)}'),
              if (teacherName != 'N/A') Text('Teacher: $teacherName'),

              if (record.modality != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: Chip(
                    label: Text(record.modality!),
                    padding: EdgeInsets.zero,
                  ),
                ),
              if (record.remark != null && record.remark!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6.0),
                  child: Text(
                    'Note: ${record.remark}',
                    style: const TextStyle(fontStyle: FontStyle.italic),
                  ),
                ),
            ],
          ),
        ),
      ),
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
        if (planner.activeScheduleId == null)
          const Card(
            child: ListTile(
              title: Text('No active schedule. Go to Management to add one.'),
            ),
          ),
        if (upcoming.isEmpty &&
            !planner.isLoading &&
            planner.activeScheduleId != null)
          const Card(
            child: ListTile(title: Text('No upcoming classes found.')),
          ),
        ...upcoming.map(
          (scheduledClass) =>
              _UpcomingClassCard(scheduledClass: scheduledClass),
        ),
        if (planner.isLoading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: CircularProgressIndicator(),
            ),
          )
        else if (planner.activeScheduleId != null)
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

  Future<void> _refreshAll(BuildContext context) async {
    // This centralized refresh ensures both providers fetch the latest data from the DB,
    // keeping the UI consistent after any attendance marking action.
    final subjectProvider = context.read<SubjectProvider>();
    final plannerProvider = context.read<PlannerProvider>();
    await Future.wait([
      subjectProvider.fetchTodaysRecords(),
      plannerProvider.loadInitialSchedule(),
    ]);
  }

  void _markAttendance(
    BuildContext context,
    AttendanceStatus status,
  ) async {
    final subjectProvider = context.read<SubjectProvider>();

    // Per user feedback, marking attendance for a future class should still create
    // a record with today's timestamp, so it appears in "Recorded Today".
    final recordTimestamp = DateTime.now();

    final record = AttendanceRecord(
      subjectId: scheduledClass.subject.id!,
      timestamp: recordTimestamp,
      status: status,
      teacherId: scheduledClass.teacher?.id,
      modality: scheduledClass.modality,
      startTime: scheduledClass.startTime,
      endTime: scheduledClass.endTime,
      timetableEntryId: scheduledClass.timetableId,
      scheduleExceptionId: scheduledClass.exceptionId,
    );
    await subjectProvider.markAttendance(record);

    if (context.mounted) {
      await _refreshAll(context);
    }
  }

  void _showMarkingScreen(BuildContext context, AttendanceStatus status) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MarkAttendanceScreen(
          subject: scheduledClass.subject,
          status: status,
          // Passing the whole object to pre-fill the form
          scheduledClass: scheduledClass, 
        ),
      ),
    ).then((_) {
      // When returning, always perform a full refresh to ensure UI consistency,
      // regardless of what happened on the MarkAttendanceScreen.
      if (context.mounted) {
        _refreshAll(context);
      }
    });
  }

  void _showDetailsDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) {
        final teacherProvider = ctx.read<TeacherProvider>();
        final plannerProvider = ctx.read<PlannerProvider>();
        final departmentName =
            teacherProvider.getDepartmentName(
              scheduledClass.subject.departmentId,
            ) ??
            'N/A';

        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                scheduledClass.subject.name,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text('Department: $departmentName'),
              Text(
                'Time: ${DateFormat.jm().format(DateTime.parse("2022-01-01 ${scheduledClass.startTime}"))} - ${DateFormat.jm().format(DateTime.parse("2022-01-01 ${scheduledClass.endTime}"))}',
              ),
              if (scheduledClass.teacher != null)
                Text('Teacher: ${scheduledClass.teacher!.name}'),
              if (scheduledClass.modality != null)
                Text('Modality: ${scheduledClass.modality}'),
              const Divider(height: 24),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (scheduledClass.exceptionId != null)
                    TextButton.icon(
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      label: const Text(
                        'Delete One-off Class',
                        style: TextStyle(color: Colors.red),
                      ),
                      onPressed: () async {
                        await plannerProvider.deleteScheduleException(
                          scheduledClass.exceptionId!,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                    )
                  else if (scheduledClass.timetableId != null)
                    TextButton.icon(
                      icon: const Icon(
                        Icons.event_busy_outlined,
                        color: Colors.orange,
                      ),
                      label: const Text(
                        'Cancel Class for Today',
                        style: TextStyle(color: Colors.orange),
                      ),
                      onPressed: () async {
                        final exception = ScheduleException(
                          date: scheduledClass.date,
                          status: ExceptionStatus.cancelled,
                          timetableId: scheduledClass.timetableId!,
                          scheduleId: scheduledClass.timetableEntry!.scheduleId,
                        );
                        await plannerProvider.addScheduleException(exception);
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                    ),
                  if (scheduledClass.timetableEntry != null)
                    TextButton.icon(
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit Recurring Schedule'),
                      onPressed: () {
                        Navigator.pop(ctx);
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          builder: (_) => AddEditScheduleDialog(
                            timetableEntry: scheduledClass.timetableEntry!,
                            scheduleId:
                                scheduledClass.timetableEntry!.scheduleId,
                          ),
                        );
                      },
                    ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  void _showQuickInfo(BuildContext context) {
    final teacher = scheduledClass.teacher;
    final modality = scheduledClass.modality;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              scheduledClass.subject.name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              '${DateFormat.jm().format(DateTime.parse("2022-01-01 ${scheduledClass.startTime}"))} - ${DateFormat.jm().format(DateTime.parse("2022-01-01 ${scheduledClass.endTime}"))}',
            ),
            if (teacher != null) Text('Teacher: ${teacher.name}'),
            if (modality != null) Text('Modality: $modality'),
          ],
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final classDate = scheduledClass.date;
    final bool isPast = classDate.isBefore(
      DateTime(now.year, now.month, now.day),
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      color: isPast ? Colors.grey.shade300 : null,
      child: InkWell(
        onTap: () =>
            _showQuickInfo(context), // Changed: tap now shows quick info
        onLongPress: () =>
            _showDetailsDialog(context), // Changed: long press shows actions
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                DateFormat.yMMMEd().format(scheduledClass.date),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const Divider(),
              Text(
                scheduledClass.subject.name,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                '${DateFormat.jm().format(DateTime.parse("2022-01-01 ${scheduledClass.startTime}"))} - ${DateFormat.jm().format(DateTime.parse("2022-01-01 ${scheduledClass.endTime}"))}',
              ),
              if (scheduledClass.teacher != null)
                Text('Teacher: ${scheduledClass.teacher!.name}'),
              if (scheduledClass.modality != null)
                Chip(
                  label: Text(scheduledClass.modality!),
                  padding: EdgeInsets.zero,
                ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  FilledButton.icon(
                    onPressed: () =>
                        _markAttendance(context, AttendanceStatus.missed),
                    onLongPress: () =>
                        _showMarkingScreen(context, AttendanceStatus.missed),
                    icon: const Icon(Icons.close),
                    label: const Text('Missed'),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.red.shade700,
                      foregroundColor: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: () =>
                        _markAttendance(context, AttendanceStatus.attended),
                    onLongPress: () =>
                        _showMarkingScreen(context, AttendanceStatus.attended),
                    icon: const Icon(Icons.check),
                    label: const Text('Attended'),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.green.shade700,
                      foregroundColor: Colors.white,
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
