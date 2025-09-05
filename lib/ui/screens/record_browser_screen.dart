import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/attendance_record.dart';
import '../../models/subject.dart';
import '../../providers/subject_provider.dart';

class RecordBrowserScreen extends StatelessWidget {
  final Subject subject;

  const RecordBrowserScreen({super.key, required this.subject});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<SubjectProvider>(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        title: Text('${subject.name} History'),
      ),
      body: FutureBuilder<List<AttendanceRecord>>(
        future: provider.getRecordsForSubject(subject.id!),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text('No attendance records yet.'),
            );
          }

          final records = snapshot.data!;

          return ListView.builder(
            itemCount: records.length,
            itemBuilder: (context, index) {
              final record = records[index];
              final isAttended = record.status == AttendanceStatus.attended;

              return ListTile(
                leading: Icon(
                  isAttended ? Icons.check_circle : Icons.cancel,
                  color: isAttended ? Colors.green : Colors.red,
                ),
                title: Text(isAttended ? 'Attended' : 'Missed'),
                subtitle: Text(
                  DateFormat.yMMMd().add_jm().format(record.timestamp),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _confirmDelete(context, provider, record),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _confirmDelete(BuildContext context, SubjectProvider provider,
      AttendanceRecord record) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Record?'),
        content: const Text(
            'Are you sure you want to delete this record? This will update your attendance percentage.'),
        actions: [
          TextButton(
            child: const Text('Cancel'),
            onPressed: () => Navigator.of(context).pop(false),
          ),
          TextButton(
            child: const Text('Delete'),
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await provider.deleteRecord(record);
      // The screen will be rebuilt by the provider's notifyListeners, but a pop is needed to refresh the previous screen
      if(context.mounted) Navigator.of(context).pop();
    }
  }
}
