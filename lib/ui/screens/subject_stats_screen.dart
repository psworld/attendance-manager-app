import 'dart:collection';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../models/attendance_record.dart';
import '../../models/subject.dart';
import '../../providers/subject_provider.dart';
import 'record_browser_screen.dart';

class SubjectStatsScreen extends StatefulWidget {
  final Subject subject;

  const SubjectStatsScreen({super.key, required this.subject});

  @override
  State<SubjectStatsScreen> createState() => _SubjectStatsScreenState();
}

class _SubjectStatsScreenState extends State<SubjectStatsScreen> {
  late Future<List<AttendanceRecord>> _recordsFuture;

  @override
  void initState() {
    super.initState();
    _recordsFuture = _loadRecords();
  }

  Future<List<AttendanceRecord>> _loadRecords() {
    return Provider.of<SubjectProvider>(
      context,
      listen: false,
    ).getRecordsForSubject(widget.subject.id!);
  }

  // Method to refresh the state
  void _refreshData() {
    setState(() {
      _recordsFuture = _loadRecords();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Use a Consumer to get the latest subject data
    final subject = context.watch<SubjectProvider>().subjects.firstWhere(
      (s) => s.id == widget.subject.id,
      orElse: () => widget.subject, // Fallback to initial subject
    );

    return Scaffold(
      appBar: AppBar(title: Text(subject.name)),
      body: FutureBuilder<List<AttendanceRecord>>(
        future: _recordsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: Text('No data found.'));
          }

          final records = snapshot.data!;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _OverallStatsCard(
                  subject: subject,
                  onUpdate: _refreshData, // Pass refresh callback
                ),
                const SizedBox(height: 16),
                if (records.isNotEmpty) _ModalityStatsCard(records: records),
                const SizedBox(height: 24),
                FilledButton.icon(
                  icon: const Icon(Icons.history),
                  label: const Text('View Full History'),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => RecordBrowserScreen(
                          initialSubjectId: widget.subject.id,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _OverallStatsCard extends StatelessWidget {
  final Subject subject;
  final VoidCallback onUpdate;

  const _OverallStatsCard({required this.subject, required this.onUpdate});

  void _showEditDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) =>
          _EditOverallStatsDialog(subject: subject, onUpdate: onUpdate),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final classesToAttend = subject.classesToAttendToMeetGoal;

    int effectiveAttended = subject.attendedClasses;
    int effectiveTotal = subject.totalClasses;

    if (subject.includeCancelledInCalculation) {
      effectiveAttended += subject.canceledClasses;
      effectiveTotal += subject.canceledClasses;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Overall Progress', style: textTheme.titleLarge),
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => _showEditDialog(context),
                  tooltip: 'Edit class counts',
                ),
              ],
            ),
            const SizedBox(height: 8),
            Center(
              child: SizedBox(
                width: 120,
                height: 120,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: subject.currentPercentage / 100,
                      strokeWidth: 10,
                      backgroundColor: colorScheme.surfaceContainerHighest,
                    ),
                    Center(
                      child: Text(
                        '${subject.currentPercentage.toStringAsFixed(1)}%',
                        style: textTheme.headlineSmall,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.check_circle, color: Colors.green),
              title: const Text('Attended'),
              trailing: Text('$effectiveAttended', style: textTheme.bodyLarge),
            ),
            ListTile(
              leading: const Icon(Icons.cancel, color: Colors.red),
              title: const Text('Missed'),
              trailing: Text(
                '${effectiveTotal - effectiveAttended}',
                style: textTheme.bodyLarge,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.functions),
              title: const Text('Total'),
              trailing: Text('$effectiveTotal', style: textTheme.bodyLarge),
            ),
            ListTile(
              leading: const Icon(Icons.block, color: Colors.grey),
              title: const Text('Canceled'),
              trailing: Text(
                '${subject.canceledClasses}',
                style: textTheme.bodyLarge,
              ),
            ),
            SwitchListTile(
              title: const Text('Include cancelled classes in calculation'),
              value: subject.includeCancelledInCalculation,
              onChanged: (value) {
                final updatedSubject = Subject.fromMap(subject.toMap());
                updatedSubject.includeCancelledInCalculation = value;
                context
                    .read<SubjectProvider>()
                    .updateSubject(updatedSubject)
                    .then((_) => onUpdate());
              },
            ),
            const Divider(),
            if (classesToAttend > 0)
              ListTile(
                leading: Icon(Icons.track_changes, color: colorScheme.primary),
                title: Text(
                  'Attend next $classesToAttend class(es) to meet your goal of ${subject.requiredPercentage}% attendance.',
                ),
              )
            else
              ListTile(
                leading: Icon(Icons.thumb_up, color: Colors.green.shade700),
                title: const Text(
                  'You have met your attendance goal. Keep it up!',
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ModalityStatsCard extends StatelessWidget {
  final List<AttendanceRecord> records;

  const _ModalityStatsCard({required this.records});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final modalityStats = _calculateModalityStats();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('By Modality', style: textTheme.titleLarge),
            const SizedBox(height: 8),
            if (modalityStats.isEmpty)
              const ListTile(title: Text('No modality data recorded.')),
            ...modalityStats.entries.map((entry) {
              final modality = entry.key;
              final stats = entry.value;
              final total = stats['attended']! + stats['missed']!;
              final percentage = total > 0
                  ? (stats['attended']! / total) * 100
                  : 0;

              return ExpansionTile(
                title: Text(modality, style: textTheme.titleMedium),
                trailing: Text(
                  '${percentage.toStringAsFixed(0)}%',
                  style: textTheme.titleMedium,
                ),
                children: [
                  ListTile(
                    dense: true,
                    title: const Text('Attended'),
                    trailing: Text('${stats['attended']} / $total'),
                  ),
                  ListTile(
                    dense: true,
                    title: const Text('Missed'),
                    trailing: Text('${stats['missed']}'),
                  ),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }

  Map<String, Map<String, int>> _calculateModalityStats() {
    final stats = <String, Map<String, int>>{};

    for (final record in records) {
      final modality = record.modality?.trim() ?? 'Unknown';
      if (modality.isEmpty) continue;

      stats.putIfAbsent(modality, () => {'attended': 0, 'missed': 0});

      if (record.status == AttendanceStatus.attended) {
        stats[modality]!['attended'] =
            (stats[modality]!['attended'] ?? 0) + record.classCount;
      } else {
        stats[modality]!['missed'] =
            (stats[modality]!['missed'] ?? 0) + record.classCount;
      }
    }
    return SplayTreeMap.from(stats, (a, b) => a.compareTo(b));
  }
}

class _EditOverallStatsDialog extends StatefulWidget {
  final Subject subject;
  final VoidCallback onUpdate;

  const _EditOverallStatsDialog({
    required this.subject,
    required this.onUpdate,
  });

  @override
  State<_EditOverallStatsDialog> createState() =>
      _EditOverallStatsDialogState();
}

class _EditOverallStatsDialogState extends State<_EditOverallStatsDialog> {
  final _formKey = GlobalKey<FormState>();
  late int _attendedClasses;
  late int _totalClasses;
  late int _canceledClasses;

  @override
  void initState() {
    super.initState();
    _attendedClasses = widget.subject.attendedClasses;
    _totalClasses = widget.subject.totalClasses;
    _canceledClasses = widget.subject.canceledClasses;
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();

      final subjectProvider = context.read<SubjectProvider>();
      final updatedSubject = Subject.fromMap(widget.subject.toMap());
      updatedSubject.attendedClasses = _attendedClasses;
      updatedSubject.totalClasses = _totalClasses;
      updatedSubject.canceledClasses = _canceledClasses;

      subjectProvider.updateSubject(updatedSubject).then((_) {
        widget.onUpdate(); // Trigger refresh on the parent screen
        Navigator.of(context).pop();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Class Counts'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              initialValue: _attendedClasses.toString(),
              decoration: const InputDecoration(
                labelText: 'Attended Classes',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onSaved: (value) => _attendedClasses = int.parse(value ?? '0'),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Cannot be empty';
                }
                final attended = int.tryParse(value) ?? -1;
                if (attended < 0) {
                  return 'Must be a positive number';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              initialValue: _totalClasses.toString(),
              decoration: const InputDecoration(
                labelText: 'Total Classes',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onSaved: (value) => _totalClasses = int.parse(value ?? '0'),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Cannot be empty';
                }
                final total = int.tryParse(value) ?? -1;
                final attended = _attendedClasses;
                if (total < 0) {
                  return 'Must be a positive number';
                } else if (total < attended) {
                  return 'Total cannot be less than attended';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              initialValue: _canceledClasses.toString(),
              decoration: const InputDecoration(
                labelText: 'Canceled Classes',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onSaved: (value) => _canceledClasses = int.parse(value ?? '0'),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Cannot be empty';
                }
                final canceled = int.tryParse(value) ?? -1;
                if (canceled < 0) {
                  return 'Must be a positive number';
                }
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Save')),
      ],
    );
  }
}
