import 'package:attendance_manager_app/providers/auth_provider.dart';
import 'package:attendance_manager_app/providers/planner_provider.dart';
import 'package:attendance_manager_app/ui/screens/management_dashboard_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/subject_provider.dart';
import '../../providers/teacher_provider.dart';
import '../../services/backup_service.dart';
import '../../services/test_data_service.dart';
import '../widgets/add_edit_subject_dialog.dart';
import '../widgets/subject_card.dart';

enum _Menu {
  dashboard,
  backup,
  restore,
  reset,
  generateData,
}

class SubjectsScreen extends StatefulWidget {
  const SubjectsScreen({super.key});

  @override
  State<SubjectsScreen> createState() => _SubjectsScreenState();
}

class _SubjectsScreenState extends State<SubjectsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Data is already fetched on app start, but this ensures it if needed.
      Provider.of<SubjectProvider>(context, listen: false).fetchSubjects();
    });
  }

  void _handleMenuSelection(_Menu item) {
    final dbHelper = context.read<AuthProvider>().databaseHelper!;
    final subjectProvider = Provider.of<SubjectProvider>(context, listen: false);
    final teacherProvider = Provider.of<TeacherProvider>(context, listen: false);
    final plannerProvider = Provider.of<PlannerProvider>(context, listen: false);
    final backupService = BackupService(subjectProvider, teacherProvider, dbHelper);

    switch (item) {
      case _Menu.dashboard:
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ManagementDashboardScreen()));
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
            'This will overwrite all current data. Are you sure you want to continue?'),
        actions: [
          TextButton(
            child: const Text('Cancel'),
            onPressed: () => Navigator.of(context).pop(false),
          ),
          TextButton(
            child: const Text('Restore'),
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      if (!context.mounted) return;
      service.restoreData(context);
    }
  }

  void _confirmGenerateData(BuildContext context) async {
    final dbHelper = context.read<AuthProvider>().databaseHelper!;
    final subjectProvider = Provider.of<SubjectProvider>(context, listen: false);
    final teacherProvider = Provider.of<TeacherProvider>(context, listen: false);
    final plannerProvider = Provider.of<PlannerProvider>(context, listen: false);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Generate Test Data?'),
        content: const Text(
            'This will permanently delete all current data and replace it with a large set of sample data for testing. Are you sure?'),
        actions: [
          TextButton(
            child: const Text('Cancel'),
            onPressed: () => Navigator.of(context).pop(false),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.purple),
            child: const Text('Generate'),
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      final testDataService =
          TestDataService(subjectProvider, teacherProvider, plannerProvider, dbHelper);
      await testDataService.generateAndInsertData();
    }
  }

  void _confirmReset(BuildContext context) async {
    final subjectProvider = Provider.of<SubjectProvider>(context, listen: false);
    final teacherProvider = Provider.of<TeacherProvider>(context, listen: false);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset All Data?'),
        content: const Text(
            'This will permanently delete all subjects, teachers, and records. This action cannot be undone. Are you sure?'),
        actions: [
          TextButton(
            child: const Text('Cancel'),
            onPressed: () => Navigator.of(context).pop(false),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Reset Data'),
            onPressed: () => Navigator.of(context).pop(true),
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('All Subjects'),
        actions: [
          PopupMenuButton<_Menu>(
            onSelected: _handleMenuSelection,
            itemBuilder: (BuildContext context) => <PopupMenuEntry<_Menu>>[
              const PopupMenuItem<_Menu>(
                value: _Menu.dashboard,
                child: ListTile(
                  leading: Icon(Icons.dashboard_customize_outlined),
                  title: Text('Management Dashboard'),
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
                  leading: Icon(Icons.settings_backup_restore, color: Colors.green),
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
      body: Consumer<SubjectProvider>(
        builder: (context, provider, child) {
          if (provider.subjects.isEmpty) {
            return Center(
              child: Text(
                'No subjects yet.\nTap the "+" button to add your first one!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 16,
                ),
              ),
            );
          } else {
            return ListView.builder(
              padding: const EdgeInsets.all(8.0),
              itemCount: provider.subjects.length,
              itemBuilder: (context, index) {
                final subject = provider.subjects[index];
                return SubjectCard(subject: subject);
              },
            );
          }
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            builder: (_) => const AddEditSubjectDialog(),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
