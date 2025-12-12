import 'package:attendance_manager_app/models/department.dart';
import 'package:attendance_manager_app/models/schedule.dart';
import 'package:attendance_manager_app/providers/auth_provider.dart';
import 'package:attendance_manager_app/providers/planner_provider.dart';
import 'package:attendance_manager_app/providers/teacher_provider.dart';
import 'package:attendance_manager_app/services/cloud_schedule_service.dart';
import 'package:attendance_manager_app/ui/screens/department_details_screen.dart';
import 'package:attendance_manager_app/ui/widgets/add_edit_department_dialog.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class ManagementDashboardScreen extends StatelessWidget {
  const ManagementDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Management Dashboard'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(icon: Icon(Icons.business), text: 'Departments'),
              Tab(icon: Icon(Icons.schedule), text: 'Schedules'),
              Tab(icon: Icon(Icons.category), text: 'Modalities'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _DepartmentsManagementTab(),
            _SchedulesManagementTab(),
            _ModalitiesManagementTab(),
          ],
        ),
      ),
    );
  }
}

//############################################################################
// Departments Tab
//############################################################################
class _DepartmentsManagementTab extends StatelessWidget {
  const _DepartmentsManagementTab();

  void _confirmDelete(BuildContext context, Department department) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Department?'),
        content: Text(
          'Are you sure you want to delete "${department.name}"? This will also delete all associated subjects and teachers. This action cannot be undone.',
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
      await context.read<TeacherProvider>().deleteDepartment(department.id!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TeacherProvider>();
    final departments = provider.departments;

    return Scaffold(
      body: ListView.builder(
        itemCount: departments.length,
        itemBuilder: (context, index) {
          final department = departments[index];
          return ListTile(
            title: Text(department.name),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      DepartmentDetailsScreen(department: department),
                ),
              );
            },
            onLongPress: () {
              showModalBottomSheet(
                context: context,
                builder: (ctx) => Wrap(
                  children: <Widget>[
                    ListTile(
                      leading: const Icon(Icons.edit_outlined),
                      title: const Text('Edit'),
                      onTap: () {
                        Navigator.pop(ctx); // Dismiss bottom sheet
                        showDialog(
                          context: context,
                          builder: (_) =>
                              AddEditDepartmentDialog(department: department),
                        );
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.delete_outline),
                      title: const Text('Delete'),
                      onTap: () {
                        Navigator.pop(ctx); // Dismiss bottom sheet
                        _confirmDelete(context, department);
                      },
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showDialog(
          context: context,
          builder: (_) => const AddEditDepartmentDialog(),
        ),
        child: const Icon(Icons.add),
      ),
    );
  }
}

//############################################################################
// Schedules Tab
//############################################################################
class _SchedulesManagementTab extends StatefulWidget {
  const _SchedulesManagementTab();

  @override
  State<_SchedulesManagementTab> createState() =>
      _SchedulesManagementTabState();
}

class _SchedulesManagementTabState extends State<_SchedulesManagementTab>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TabBar(
        controller: _tabController,
        labelColor: Theme.of(context).colorScheme.primary,
        unselectedLabelColor: Theme.of(context).colorScheme.onSurfaceVariant,
        indicatorSize: TabBarIndicatorSize.label,
        tabs: const [
          Tab(text: 'Custom Schedules'),
          Tab(text: 'Cloud Schedules'),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _LocalSchedulesView(),
          _CloudSchedulesView(tabController: _tabController),
        ],
      ),
    );
  }
}

// --- Local Schedules View ---
class _LocalSchedulesView extends StatelessWidget {
  void _showAddEditDialog(BuildContext context, {Schedule? schedule}) async {
    final nameController = TextEditingController(text: schedule?.name);
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(schedule == null ? 'Add Schedule' : 'Edit Schedule'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: nameController,
            decoration: const InputDecoration(labelText: 'Schedule Name'),
            validator: (v) => v!.trim().isEmpty ? 'Name cannot be empty' : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.of(context).pop(true);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      final planner = context.read<PlannerProvider>();
      if (schedule == null) {
        await planner.addSchedule(nameController.text.trim());
      } else {
        schedule.name = nameController.text.trim();
        await planner.updateSchedule(schedule);
      }
    }
  }

  void _confirmDelete(BuildContext context, Schedule schedule) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Schedule?'),
        content: Text(
          'Are you sure you want to delete "${schedule.name}"? All timetable entries for this schedule will be removed. This cannot be undone.',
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
      await context.read<PlannerProvider>().deleteSchedule(schedule.id!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PlannerProvider>();
    final schedules = provider.schedules;
    final activeScheduleId = provider.activeScheduleId;

    return Scaffold(
      body: ListView.builder(
        itemCount: schedules.length,
        itemBuilder: (context, index) {
          final schedule = schedules[index];
          final isActive = schedule.id == activeScheduleId;
          return ListTile(
            title: Text(
              schedule.name,
              style: TextStyle(
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            leading: Radio<int?>(
              value: schedule.id,
              groupValue: activeScheduleId,
              onChanged: (id) => provider.setActiveSchedule(id!),
            ),
            trailing: schedule.isEditable
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () =>
                            _showAddEditDialog(context, schedule: schedule),
                      ),
                      if (schedules.length > 1 && !isActive)
                        IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.red,
                          ),
                          onPressed: () => _confirmDelete(context, schedule),
                        ),
                    ],
                  )
                : Tooltip(
                    message: 'Default schedule cannot be edited',
                    child: Icon(
                      Icons.lock_outline,
                      color: Theme.of(context).disabledColor,
                    ),
                  ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddEditDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }
}

// --- Cloud Schedules View ---
class _CloudSchedulesView extends StatefulWidget {
  final TabController tabController;
  const _CloudSchedulesView({required this.tabController});

  @override
  State<_CloudSchedulesView> createState() => _CloudSchedulesViewState();
}

class _CloudSchedulesViewState extends State<_CloudSchedulesView> {
  late Future<List<CloudScheduleTemplate>> _cloudSchedulesFuture;

  @override
  void initState() {
    super.initState();
    _cloudSchedulesFuture = CloudScheduleService().getCloudScheduleTemplates();
  }

  Future<void> _downloadSchedule(CloudScheduleTemplate template) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Download Schedule?'),
        content: Text(
          'This will create a local, editable copy of "${template.schedule.name}". Any required departments and subjects will be created automatically if they don\'t exist.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Download'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final dbHelper = context.read<AuthProvider>().databaseHelper;
    if (dbHelper == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Database not available. Please login again.'),
          ),
        );
      }
      return;
    }

    try {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Downloading...')));
      await dbHelper.copyCloudSchedule(template);
      await context.read<PlannerProvider>().fetchSchedules();
      if (!mounted) return;
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Schedule copied successfully!')),
      );
      // Switch to the custom schedules tab to show the new schedule
      widget.tabController.animateTo(0);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to copy schedule: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<CloudScheduleTemplate>>(
      future: _cloudSchedulesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text('No cloud schedules found.'));
        }

        final templates = snapshot.data!;
        return ListView.builder(
          itemCount: templates.length,
          itemBuilder: (context, index) {
            final template = templates[index];
            return ListTile(
              title: Text(template.schedule.name),
              subtitle: Text('${template.entries.length} weekly classes'),
              trailing: IconButton(
                icon: const Icon(Icons.download_for_offline_outlined),
                tooltip: 'Download to Custom Schedules',
                onPressed: () => _downloadSchedule(template),
              ),
            );
          },
        );
      },
    );
  }
}

//############################################################################
// Modalities Tab
//############################################################################
class _ModalitiesManagementTab extends StatelessWidget {
  const _ModalitiesManagementTab();

  void _showAddDialog(BuildContext context) async {
    final nameController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Modality Type'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: nameController,
            decoration: const InputDecoration(labelText: 'Modality Name'),
            validator: (v) => v!.trim().isEmpty ? 'Name cannot be empty' : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.of(context).pop(true);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await context.read<TeacherProvider>().addModalitySuggestion(
        nameController.text.trim(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TeacherProvider>();
    final modalities = provider.modalitySuggestions;

    return Scaffold(
      body: ListView.builder(
        itemCount: modalities.length,
        itemBuilder: (context, index) {
          final modality = modalities[index];
          return ListTile(
            title: Text(modality),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: () => provider.deleteModalitySuggestion(modality),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }
}
