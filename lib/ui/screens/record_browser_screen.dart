import 'package:attendance_manager_app/providers/teacher_provider.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/attendance_record.dart';
import '../../models/subject.dart';
import '../../providers/subject_provider.dart';
import 'record_details_screen.dart';

class RecordBrowserScreen extends StatefulWidget {
  final Subject subject;

  const RecordBrowserScreen({super.key, required this.subject});

  @override
  State<RecordBrowserScreen> createState() => _RecordBrowserScreenState();
}

class _RecordBrowserScreenState extends State<RecordBrowserScreen> {
  late Future<List<AttendanceRecord>> _allRecordsFuture;
  List<AttendanceRecord> _allRecords = [];
  List<AttendanceRecord> _filteredRecords = [];
  DateTimeRange? _selectedDateRange;
  String? _selectedModality;
  Set<String> _availableModalities = {};

  @override
  void initState() {
    super.initState();
    _allRecordsFuture = _loadRecords();
  }

  Future<List<AttendanceRecord>> _loadRecords() {
    return Provider.of<SubjectProvider>(context, listen: false)
        .getRecordsForSubject(widget.subject.id!);
  }

  void _extractModalities() {
    final modalities = <String>{};
    for (var record in _allRecords) {
      if (record.modality != null && record.modality!.isNotEmpty) {
        modalities.add(record.modality!);
      }
    }
    _availableModalities = modalities;
  }

  void _applyFilter() {
    if (!mounted) return;
    setState(() {
      List<AttendanceRecord> tempRecords = List.from(_allRecords);

      // Filter by date range
      if (_selectedDateRange != null) {
        final start = _selectedDateRange!.start;
        final end = _selectedDateRange!.end;
        tempRecords = tempRecords.where((record) {
          final recordDate = DateTime(record.timestamp.year,
              record.timestamp.month, record.timestamp.day);
          return !recordDate.isBefore(start) && !recordDate.isAfter(end);
        }).toList();
      }

      // Filter by modality
      if (_selectedModality != null) {
        tempRecords = tempRecords
            .where((record) => record.modality == _selectedModality)
            .toList();
      }

      _filteredRecords = tempRecords;
    });
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final firstDate = DateTime(now.year - 5, now.month, now.day);
    final lastDate = now;

    final picked = await showDateRangePicker(
      context: context,
      firstDate: firstDate,
      lastDate: lastDate,
      initialDateRange: _selectedDateRange,
    );

    if (picked != null) {
      _selectedDateRange = picked;
      _applyFilter();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.subject.name} History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _pickDateRange,
            tooltip: 'Filter by date',
          ),
        ],
      ),
      body: FutureBuilder<List<AttendanceRecord>>(
        future: _allRecordsFuture,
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

          if (_allRecords.isEmpty) {
            _allRecords = snapshot.data!;
            _filteredRecords = List.from(_allRecords);
            _extractModalities();
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildFilterChips(),
              Expanded(
                child: _filteredRecords.isEmpty
                    ? const Center(child: Text('No records match your filters.'))
                    : _buildRecordList(),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFilterChips() {
    if (_availableModalities.isEmpty && _selectedDateRange == null) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            if (_selectedDateRange != null)
              Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: Chip(
                  label: Text(
                    '${DateFormat.yMMMd().format(_selectedDateRange!.start)} - ${DateFormat.yMMMd().format(_selectedDateRange!.end)}',
                  ),
                  onDeleted: () {
                    _selectedDateRange = null;
                    _applyFilter();
                  },
                ),
              ),
            ..._availableModalities.map((modality) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4.0),
                child: ChoiceChip(
                  label: Text(modality),
                  selected: _selectedModality == modality,
                  onSelected: (selected) {
                    setState(() {
                      _selectedModality = selected ? modality : null;
                      _applyFilter();
                    });
                  },
                ),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildRecordList() {
    final teacherProvider = context.read<TeacherProvider>();

    return ListView.builder(
      padding: const EdgeInsets.only(top: 4),
      itemCount: _filteredRecords.length,
      itemBuilder: (context, index) {
        final record = _filteredRecords[index];
        final isAttended = record.status == AttendanceStatus.attended;
        final teacher = record.teacherId != null
            ? teacherProvider.getTeacherById(record.teacherId!)
            : null;

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: ListTile(
            leading: Icon(
              isAttended ? Icons.check_circle_outline : Icons.highlight_off,
              color: isAttended ? Colors.green : Colors.red,
              size: 32,
            ),
            title: Text(DateFormat.yMMMEd().format(record.timestamp)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(record.objective ?? 'No objective recorded'),
                if (teacher != null) 
                  Text('Teacher: ${teacher.name}', style: const TextStyle(fontStyle: FontStyle.italic)),
              ],
            ),
            isThreeLine: teacher != null,
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => RecordDetailsScreen(record: record),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
