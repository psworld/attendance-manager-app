import 'package:attendance_manager_app/models/subject.dart';
import 'package:attendance_manager_app/providers/planner_provider.dart';
import 'package:attendance_manager_app/providers/subject_provider.dart';
import 'package:attendance_manager_app/ui/widgets/add_edit_schedule_dialog.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final planner = context.watch<PlannerProvider>();
    final schedules = planner.schedules;
    final activeScheduleId = planner.activeScheduleId;
    final initialIndex = DateTime.now().weekday - 1;

    return DefaultTabController(
      length: 7,
      initialIndex: initialIndex,
      child: Scaffold(
        appBar: AppBar(
          title: schedules.isEmpty
              ? const Text('My Schedule')
              : DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: activeScheduleId,
                    onChanged: (id) {
                      if (id != null) {
                        planner.setActiveSchedule(id);
                      }
                    },
                    items: schedules
                        .map(
                          (s) => DropdownMenuItem(
                            value: s.id,
                            child: Text(s.name),
                          ),
                        )
                        .toList(),
                  ),
                ),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Mon'),
              Tab(text: 'Tue'),
              Tab(text: 'Wed'),
              Tab(text: 'Thu'),
              Tab(text: 'Fri'),
              Tab(text: 'Sat'),
              Tab(text: 'Sun'),
            ],
          ),
        ),
        body: TabBarView(
          children: List.generate(
            7,
            (index) => _DayScheduleView(dayOfWeek: index + 1),
          ),
        ),
        floatingActionButton: activeScheduleId == null
            ? null
            : FloatingActionButton(
                onPressed: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) =>
                        AddEditScheduleDialog(scheduleId: activeScheduleId),
                  );
                },
                child: const Icon(Icons.add),
              ),
      ),
    );
  }
}

class _DayScheduleView extends StatelessWidget {
  final int dayOfWeek;
  const _DayScheduleView({required this.dayOfWeek});

  @override
  Widget build(BuildContext context) {
    final planner = context.watch<PlannerProvider>();
    final subjects = context.watch<SubjectProvider>().subjects;
    final subjectsMap = {for (var s in subjects) s.id: s};

    if (planner.activeScheduleId == null) {
      return const Center(
        child: Text('Please add a schedule in the management dashboard.'),
      );
    }

    final entries = planner.timetable
        .where((e) => e.dayOfWeek == dayOfWeek)
        .toList();

    if (entries.isEmpty) {
      return const Center(child: Text('No classes scheduled for this day.'));
    }

    return ListView.builder(
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        final subject =
            subjectsMap[entry.subjectId] ??
            Subject(name: 'Unknown', departmentId: -1);
        final startTime = DateFormat.jm().format(
          DateTime.parse('2022-01-01 ${entry.startTime}'),
        );
        final endTime = DateFormat.jm().format(
          DateTime.parse('2022-01-01 ${entry.endTime}'),
        );

        return ListTile(
          title: Text(subject.name),
          subtitle: Text('$startTime - $endTime'),
          trailing: const Icon(Icons.edit_outlined),
          onTap: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              builder: (_) => AddEditScheduleDialog(
                timetableEntry: entry,
                scheduleId: planner.activeScheduleId,
              ),
            );
          },
        );
      },
    );
  }
}
