import 'dart:collection';

import 'package:attendance_manager_app/ui/widgets/edit_attendance_record_dialog.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../models/attendance_record.dart';
import '../../models/subject.dart';
import '../../providers/subject_provider.dart';
import '../../providers/teacher_provider.dart';

class RecordBrowserScreen extends StatefulWidget {
  final Subject subject;

  const RecordBrowserScreen({super.key, required this.subject});

  @override
  State<RecordBrowserScreen> createState() => _RecordBrowserScreenState();
}

class _RecordBrowserScreenState extends State<RecordBrowserScreen> {
  late Future<List<AttendanceRecord>> _recordsFuture;
  LinkedHashMap<DateTime, List<AttendanceRecord>> _events = LinkedHashMap();

  List<AttendanceRecord> _selectedRecords = [];
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  @override
  void initState() {
    super.initState();
    _recordsFuture = _loadRecords();
    _selectedDay = _focusedDay;
  }

  Future<List<AttendanceRecord>> _loadRecords() {
    final subjectProvider = Provider.of<SubjectProvider>(context, listen: false);
    return subjectProvider.getRecordsForSubject(widget.subject.id!);
  }

  void _refreshRecords() {
    setState(() {
      _recordsFuture = _loadRecords();
    });
  }

  LinkedHashMap<DateTime, List<AttendanceRecord>> _groupRecordsByDay(
      List<AttendanceRecord> records) {
    final data = LinkedHashMap<DateTime, List<AttendanceRecord>>(
      equals: isSameDay,
      hashCode: (key) => key.day * 1000000 + key.month * 10000 + key.year,
    );

    for (var record in records) {
      final date = DateTime.utc(record.timestamp.year, record.timestamp.month, record.timestamp.day);
      if (data[date] == null) {
        data[date] = [];
      }
      data[date]!.add(record);
    }
    return data;
  }

  List<AttendanceRecord> _getRecordsForDay(DateTime day) {
    return _events[DateTime.utc(day.year, day.month, day.day)] ?? [];
  }

  void _onDaySelected(DateTime selectedDay, DateTime focusedDay) {
    if (!isSameDay(_selectedDay, selectedDay)) {
      setState(() {
        _selectedDay = selectedDay;
        _focusedDay = focusedDay;
        _selectedRecords = _getRecordsForDay(selectedDay);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.subject.name} History'),
      ),
      body: FutureBuilder<List<AttendanceRecord>>(
        future: _recordsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No attendance records yet.'));
          }

          _events = _groupRecordsByDay(snapshot.data!);
          if (_selectedDay != null) {
            _selectedRecords = _getRecordsForDay(_selectedDay!);
          }

          return Column(
            children: [
              TableCalendar<AttendanceRecord>(
                firstDay: DateTime.utc(2020, 1, 1),
                lastDay: DateTime.utc(2030, 12, 31),
                focusedDay: _focusedDay,
                selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                onDaySelected: _onDaySelected,
                eventLoader: _getRecordsForDay,
                calendarStyle: const CalendarStyle(
                  todayDecoration: BoxDecoration(
                    color: Colors.deepPurpleAccent,
                    shape: BoxShape.circle,
                  ),
                  selectedDecoration: BoxDecoration(
                    color: Colors.deepPurple,
                    shape: BoxShape.circle,
                  ),
                ),
                onPageChanged: (focusedDay) {
                  _focusedDay = focusedDay;
                },
              ),
              const SizedBox(height: 8.0),
              Expanded(
                child: _selectedRecords.isEmpty
                    ? const Center(child: Text('No records for this day.'))
                    : _buildRecordList(),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildRecordList() {
    final teacherProvider = Provider.of<TeacherProvider>(context, listen: false);

    return ListView.builder(
      itemCount: _selectedRecords.length,
      itemBuilder: (context, index) {
        final record = _selectedRecords[index];
        final isAttended = record.status == AttendanceStatus.attended;
        final teacher = record.teacherId != null
            ? teacherProvider.getTeacherById(record.teacherId!)
            : null;
        final classCountText = record.classCount > 1 ? ' (${record.classCount} classes)' : '';

        return ListTile(
          leading: Icon(
            isAttended ? Icons.check_circle : Icons.cancel,
            color: isAttended ? Colors.green : Colors.red,
          ),
          title: Text('${isAttended ? 'Attended' : 'Missed'}$classCountText'),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(DateFormat.jm().format(record.timestamp)),
              if (teacher != null) Text('Teacher: ${teacher.name}'),
              if (record.modality != null && record.modality!.isNotEmpty)
                Text('Modality: ${record.modality}'),
              if (record.remark != null && record.remark!.isNotEmpty)
                Text('Note: ${record.remark}', overflow: TextOverflow.ellipsis),
            ],
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.edit_outlined),
                onPressed: () {
                   showDialog(context: context, builder: (_) => EditAttendanceRecordDialog(record: record))
                   .then((_) => _refreshRecords());
                },
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _confirmDelete(context, record),
              ),
            ],
          ),
          isThreeLine: true,
        );
      },
    );
  }

  void _confirmDelete(BuildContext context, AttendanceRecord record) async {
    final provider = Provider.of<SubjectProvider>(context, listen: false);
    final navigator = Navigator.of(context);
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
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await provider.deleteRecord(record);
      if (mounted) {
        _refreshRecords();
        if ((await _recordsFuture).isEmpty) {
          navigator.pop();
        }
      }
    }
  }
}
