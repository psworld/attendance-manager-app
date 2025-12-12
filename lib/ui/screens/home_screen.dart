import 'package:attendance_manager_app/models/attendance_record.dart';
import 'package:attendance_manager_app/models/schedule_exception.dart';
import 'package:attendance_manager_app/models/scheduled_class_view.dart';
import 'package:attendance_manager_app/models/subject.dart';
import 'package:attendance_manager_app/models/user.dart';
import 'package:attendance_manager_app/providers/auth_provider.dart';
import 'package:attendance_manager_app/providers/planner_provider.dart';
import 'package:attendance_manager_app/providers/subject_provider.dart';
import 'package:attendance_manager_app/providers/teacher_provider.dart';
import 'package:attendance_manager_app/services/backup_service.dart';
import 'package:attendance_manager_app/services/test_data_service.dart';
import 'package:attendance_manager_app/ui/screens/manual_entry_screen.dart';
import 'package:attendance_manager_app/ui/screens/management_dashboard_screen.dart';
import 'package:attendance_manager_app/ui/screens/mark_attendance_screen.dart';
import 'package:attendance_manager_app/ui/screens/profile_screen.dart';
import 'package:attendance_manager_app/ui/screens/record_details_screen.dart';
import 'package:attendance_manager_app/ui/widgets/add_edit_schedule_dialog.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

enum _Menu { dashboard, profile, backup, restore, reset, generateData }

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
      context.read<SubjectProvider>().fetchTodaysRecords();
      context.read<PlannerProvider>().loadInitialSchedule();
    });
  }

  void _handleMenuSelection(_Menu item) {
    final dbHelper = context.read<AuthProvider>().databaseHelper!;
    final subjectProvider = Provider.of<SubjectProvider>(
      context,
      listen: false,
    );
    final teacherProvider = Provider.of<TeacherProvider>(
      context,
      listen: false,
    );
    final plannerProvider = Provider.of<PlannerProvider>(
      context,
      listen: false,
    );
    final backupService = BackupService(
      subjectProvider,
      teacherProvider,
      plannerProvider, // <-- FIX: Added the missing PlannerProvider
      dbHelper,
    );

    switch (item) {
      case _Menu.dashboard:
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const ManagementDashboardScreen()),
        );
        break;
      case _Menu.profile:
        Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const ProfileScreen()));
        break;
      case _Menu.backup:
        backupService.backupData(context);
        break;
      case _Menu.restore:
        _confirmRestore(context, backupService);
        break;
      case _Menu.generateData:
        _confirmGenerateData(context);
        break;
      case _Menu.reset:
        _confirmReset(context);
        break;
    }
  }

  void _confirmRestore(BuildContext context, BackupService service) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restore Data?'),
        content: const Text(
          'This will overwrite all current data. Are you sure?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      service.restoreData(context);
    }
  }

  void _confirmGenerateData(BuildContext context) async {
    final dbHelper = context.read<AuthProvider>().databaseHelper!;
    final subjectProvider = Provider.of<SubjectProvider>(
      context,
      listen: false,
    );
    final teacherProvider = Provider.of<TeacherProvider>(
      context,
      listen: false,
    );
    final plannerProvider = Provider.of<PlannerProvider>(
      context,
      listen: false,
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Generate Test Data?'),
        content: const Text(
          'This will delete all current data and replace it with sample data.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.purple),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Generate'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      final testDataService = TestDataService(
        subjectProvider,
        teacherProvider,
        plannerProvider,
        dbHelper,
      );
      await testDataService.generateAndInsertData();
    }
  }

  void _confirmReset(BuildContext context) async {
    final subjectProvider = Provider.of<SubjectProvider>(
      context,
      listen: false,
    );
    final teacherProvider = Provider.of<TeacherProvider>(
      context,
      listen: false,
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset All Data?'),
        content: const Text(
          'This will permanently delete all data. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Reset Data'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await subjectProvider.clearAllData();
      await teacherProvider.fetchAllData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
        actions: [
          PopupMenuButton<_Menu>(
            onSelected: _handleMenuSelection,
            itemBuilder: (BuildContext context) => <PopupMenuEntry<_Menu>>[
              if (user?.role == UserRole.admin)
                const PopupMenuItem<_Menu>(
                  value: _Menu.dashboard,
                  child: ListTile(
                    leading: Icon(Icons.dashboard_customize_outlined),
                    title: Text('Management'),
                  ),
                ),
              const PopupMenuItem<_Menu>(
                value: _Menu.profile,
                child: ListTile(
                  leading: Icon(Icons.person_outline),
                  title: Text('Profile'),
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem<_Menu>(
                value: _Menu.backup,
                child: ListTile(
                  leading: Icon(Icons.backup_outlined, color: Colors.blue),
                  title: Text('Backup Data'),
                ),
              ),
              const PopupMenuItem<_Menu>(
                value: _Menu.restore,
                child: ListTile(
                  leading: Icon(
                    Icons.settings_backup_restore,
                    color: Colors.green,
                  ),
                  title: Text('Restore Data'),
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem<_Menu>(
                value: _Menu.generateData,
                child: ListTile(
                  leading: Icon(Icons.science_outlined, color: Colors.purple),
                  title: Text('Generate Test Data'),
                ),
              ),
              const PopupMenuItem<_Menu>(
                value: _Menu.reset,
                child: ListTile(
                  leading: Icon(Icons.delete_forever, color: Colors.red),
                  title: Text('Reset All Data'),
                ),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const ManualEntryScreen()));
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
              ...todaysRecords.map((record) {
                final subject = subjectProvider.subjects.firstWhere(
                  (s) => s.id == record.subjectId,
                  orElse: () => Subject(name: 'Unknown', departmentId: -1),
                );
                final teacherName = () {
                  try {
                    final t = teachers.firstWhere(
                      (t) => t.id == record.teacherId,
                    );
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
              }),
          ],
        );
      },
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
          'This will update your attendance percentage. Are you sure?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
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
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => RecordDetailsScreen(record: record),
                  ),
                );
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
        onLongPress: () => _showActions(context),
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
                        : record.status == AttendanceStatus.canceled
                        ? Icons.cancel_outlined
                        : Icons.cancel,
                    color: record.status == AttendanceStatus.attended
                        ? Colors.green
                        : record.status == AttendanceStatus.canceled
                        ? Colors.grey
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
              if (record.objective?.trim().isNotEmpty == true)
                Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: Row(
                    children: [
                      Icon(
                        Icons.flag_outlined,
                        size: 16,
                        color: Theme.of(context).primaryColor,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Objective: ${record.objective}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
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
    final subjectProvider = context.read<SubjectProvider>();
    final plannerProvider = context.read<PlannerProvider>();
    await Future.wait([
      subjectProvider.fetchTodaysRecords(),
      plannerProvider.loadInitialSchedule(),
    ]);
  }

  void _markAttendance(BuildContext context, AttendanceStatus status) async {
    final subjectProvider = context.read<SubjectProvider>();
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
      classCount: scheduledClass.classCount,
    );
    await subjectProvider.markAttendance(record);

    if (context.mounted) {
      await _refreshAll(context);
    }
  }

  void _showMarkingScreen(BuildContext context, AttendanceStatus status) {
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) => MarkAttendanceScreen(
              subject: scheduledClass.subject,
              status: status,
              scheduledClass: scheduledClass,
            ),
          ),
        )
        .then((_) {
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
        onTap: () => _showQuickInfo(context),
        onLongPress: () => _showDetailsDialog(context),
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
                  IconButton(
                    onPressed: () =>
                        _markAttendance(context, AttendanceStatus.missed),
                    onLongPress: () =>
                        _showMarkingScreen(context, AttendanceStatus.missed),
                    icon: const Icon(Icons.close),
                    tooltip: 'Missed',
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.red.shade700,
                      foregroundColor: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: () =>
                        _markAttendance(context, AttendanceStatus.canceled),
                    onLongPress: () =>
                        _showMarkingScreen(context, AttendanceStatus.canceled),
                    icon: const Icon(Icons.block),
                    tooltip: 'Canceled',
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.grey.shade700,
                      foregroundColor: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: () =>
                        _markAttendance(context, AttendanceStatus.attended),
                    onLongPress: () =>
                        _showMarkingScreen(context, AttendanceStatus.attended),
                    icon: const Icon(Icons.check),
                    tooltip: 'Attended',
                    style: IconButton.styleFrom(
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
