import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/subject_provider.dart';
import '../../services/backup_service.dart';
import '../widgets/add_edit_subject_dialog.dart';
import '../widgets/subject_card.dart';

enum _Menu {
  backup, 
  restore,
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // Fetch subjects when the screen is first loaded.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<SubjectProvider>(context, listen: false).fetchSubjects();
    });
  }
  
  void _handleMenuSelection(_Menu item) {
    final backupService = BackupService(Provider.of<SubjectProvider>(context, listen: false));
    switch(item) {
      case _Menu.backup:
        backupService.backupData(context);
        break;
      case _Menu.restore:
        _confirmRestore(context, backupService);
        break;
    }
  }

  void _confirmRestore(BuildContext context, BackupService service) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restore Data?'),
        content: const Text('This will overwrite all current data. Are you sure you want to continue?'),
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
      service.restoreData(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance Tracker'),
        actions: [
          PopupMenuButton<_Menu>(
            onSelected: _handleMenuSelection,
            itemBuilder: (BuildContext context) => <PopupMenuEntry<_Menu>>[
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
