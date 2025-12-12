import 'package:attendance_manager_app/models/attendance_record.dart';
import 'package:attendance_manager_app/models/department.dart';
import 'package:attendance_manager_app/models/subject.dart';
import 'package:attendance_manager_app/models/teacher.dart';
import 'package:attendance_manager_app/providers/record_browser_provider.dart';
import 'package:attendance_manager_app/providers/subject_provider.dart';
import 'package:attendance_manager_app/providers/teacher_provider.dart';
import 'package:attendance_manager_app/ui/screens/record_details_screen.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class RecordBrowserScreen extends StatefulWidget {
  final int? initialSubjectId;

  const RecordBrowserScreen({super.key, this.initialSubjectId});

  @override
  State<RecordBrowserScreen> createState() => _RecordBrowserScreenState();
}

class _RecordBrowserScreenState extends State<RecordBrowserScreen> {
  @override
  void initState() {
    super.initState();
    final provider = context.read<RecordBrowserProvider>();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.initialSubjectId != null) {
        provider.applyFilters(subjectId: widget.initialSubjectId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final browserProvider = context.watch<RecordBrowserProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Record Browser')),
      body: RefreshIndicator(
        onRefresh: () => browserProvider.refresh(),
        child: Column(
          children: [
            _FilterBar(),
            _ActiveFilters(),
            Expanded(
              child:
                  browserProvider.isLoading && browserProvider.records.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : browserProvider.records.isEmpty
                  ? const Center(child: Text('No records found.'))
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0),
                      itemCount: browserProvider.records.length + 1,
                      itemBuilder: (context, index) {
                        if (index == browserProvider.records.length) {
                          return _buildLoaderOrButton(context, browserProvider);
                        }

                        final record = browserProvider.records[index];
                        final bool showDivider =
                            index == 0 ||
                            !isSameDay(
                              browserProvider.records[index - 1].timestamp,
                              record.timestamp,
                            );

                        return Column(
                          children: [
                            if (showDivider)
                              _DateDivider(date: record.timestamp),
                            _RecordListItem(record: record),
                          ],
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Widget _buildLoaderOrButton(
    BuildContext context,
    RecordBrowserProvider provider,
  ) {
    if (provider.hasMore) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16.0),
        child: Center(
          child: provider.isLoading
              ? const CircularProgressIndicator()
              : ElevatedButton(
                  onPressed: () => provider.loadMoreRecords(),
                  child: const Text('Load More'),
                ),
        ),
      );
    }
    return const SizedBox(height: 16); // No more items
  }
}

class _DateDivider extends StatelessWidget {
  final DateTime date;
  const _DateDivider({required this.date});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 8.0),
      child: Row(
        children: [
          Expanded(child: Divider(thickness: 1, endIndent: 10)),
          Text(
            DateFormat.yMMMEd().format(date),
            style: Theme.of(
              context,
            ).textTheme.labelLarge?.copyWith(color: Colors.grey.shade600),
          ),
          Expanded(child: Divider(thickness: 1, indent: 10)),
        ],
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  void _showFilterDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _FilterDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: ActionChip(
        onPressed: () => _showFilterDialog(context),
        avatar: const Icon(Icons.filter_list),
        label: const Text('Filters'),
        padding: const EdgeInsets.symmetric(horizontal: 8.0),
      ),
    );
  }
}

class _ActiveFilters extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final browserProvider = context.watch<RecordBrowserProvider>();
    final subjectProvider = context.watch<SubjectProvider>();
    final teacherProvider = context.watch<TeacherProvider>();

    final hasFilters =
        browserProvider.startDate != null ||
        browserProvider.endDate != null ||
        browserProvider.subjectId != null ||
        browserProvider.teacherId != null ||
        browserProvider.status != null;

    if (!hasFilters) {
      return const SizedBox.shrink();
    }

    String getSubjectName(int id) {
      try {
        return subjectProvider.subjects.firstWhere((s) => s.id == id).name;
      } catch (e) {
        return 'ID: $id';
      }
    }

    String getTeacherName(int id) {
      try {
        return teacherProvider.teachers.firstWhere((t) => t.id == id).name;
      } catch (e) {
        return 'ID: $id';
      }
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16.0, 0, 16.0, 8.0),
      child: Wrap(
        spacing: 8.0,
        runSpacing: 4.0,
        children: [
          if (browserProvider.startDate != null)
            Chip(
              label: Text(
                'From: ${DateFormat.yMd().format(browserProvider.startDate!)}',
              ),
            ),
          if (browserProvider.endDate != null)
            Chip(
              label: Text(
                'To: ${DateFormat.yMd().format(browserProvider.endDate!)}',
              ),
            ),
          if (browserProvider.subjectId != null)
            Chip(
              label: Text(
                'Subject: ${getSubjectName(browserProvider.subjectId!)}',
              ),
            ),
          if (browserProvider.teacherId != null)
            Chip(
              label: Text(
                'Teacher: ${getTeacherName(browserProvider.teacherId!)}',
              ),
            ),
          if (browserProvider.status != null)
            Chip(label: Text('Status: ${browserProvider.status!.name}')),
          ActionChip(
            avatar: const Icon(Icons.clear, size: 16),
            label: const Text('Clear All'),
            onPressed: () => browserProvider.clearFilters(),
          ),
        ],
      ),
    );
  }
}

class _FilterDialog extends StatefulWidget {
  const _FilterDialog();

  @override
  State<_FilterDialog> createState() => _FilterDialogState();
}

class _FilterDialogState extends State<_FilterDialog> {
  DateTime? _startDate;
  DateTime? _endDate;
  int? _selectedDepartmentId;
  int? _selectedSubjectId;
  int? _selectedTeacherId;
  AttendanceStatus? _status;

  @override
  void initState() {
    super.initState();
    final provider = context.read<RecordBrowserProvider>();
    _startDate = provider.startDate;
    _endDate = provider.endDate;
    _selectedSubjectId = provider.subjectId;
    _selectedTeacherId = provider.teacherId;
    _status = provider.status;

    if (_selectedSubjectId != null) {
      try {
        final subject = context.read<SubjectProvider>().subjects.firstWhere(
          (s) => s.id == _selectedSubjectId,
        );
        _selectedDepartmentId = subject.departmentId;
      } catch (e) {
        /* Do nothing */
      }
    }
  }

  Future<void> _selectDate(BuildContext context, bool isStart) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart ? (_startDate ?? now) : (_endDate ?? now),
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 1),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
        } else {
          _endDate = picked;
        }
      });
    }
  }

  void _apply() {
    context.read<RecordBrowserProvider>().applyFilters(
      startDate: _startDate,
      endDate: _endDate,
      subjectId: _selectedSubjectId,
      teacherId: _selectedTeacherId,
      status: _status,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final teacherProvider = context.watch<TeacherProvider>();
    final subjectProvider = context.watch<SubjectProvider>();

    final filteredSubjects = _selectedDepartmentId != null
        ? subjectProvider.subjects
              .where((s) => s.departmentId == _selectedDepartmentId)
              .toList()
        : <Subject>[];

    final filteredTeachers = _selectedDepartmentId != null
        ? teacherProvider.teachers
              .where((t) => t.departmentId == _selectedDepartmentId)
              .toList()
        : <Teacher>[];

    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 16.0,
          right: 16.0,
          top: 16.0,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Filter Records',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: InputChip(
                    label: Text(
                      _startDate == null
                          ? 'Start Date'
                          : DateFormat.yMd().format(_startDate!),
                    ),
                    onPressed: () => _selectDate(context, true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: InputChip(
                    label: Text(
                      _endDate == null
                          ? 'End Date'
                          : DateFormat.yMd().format(_endDate!),
                    ),
                    onPressed: () => _selectDate(context, false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int?>(
              initialValue: _selectedDepartmentId,
              decoration: const InputDecoration(
                labelText: 'Department',
                border: OutlineInputBorder(),
              ),
              items: teacherProvider.departments
                  .map(
                    (Department d) =>
                        DropdownMenuItem(value: d.id, child: Text(d.name)),
                  )
                  .toList(),
              onChanged: (value) {
                setState(() {
                  _selectedDepartmentId = value;
                  _selectedSubjectId = null;
                  _selectedTeacherId = null;
                });
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int?>(
              initialValue: _selectedSubjectId,
              decoration: const InputDecoration(
                labelText: 'Subject',
                border: OutlineInputBorder(),
              ),
              items: filteredSubjects
                  .map(
                    (Subject s) =>
                        DropdownMenuItem(value: s.id, child: Text(s.name)),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _selectedSubjectId = value),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int?>(
              initialValue: _selectedTeacherId,
              decoration: const InputDecoration(
                labelText: 'Teacher',
                border: OutlineInputBorder(),
              ),
              items: filteredTeachers
                  .map(
                    (Teacher t) =>
                        DropdownMenuItem(value: t.id, child: Text(t.name)),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _selectedTeacherId = value),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<AttendanceStatus?>(
              initialValue: _status,
              decoration: const InputDecoration(
                labelText: 'Status',
                border: OutlineInputBorder(),
              ),
              items: AttendanceStatus.values
                  .map((s) => DropdownMenuItem(value: s, child: Text(s.name)))
                  .toList(),
              onChanged: (value) => setState(() => _status = value),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _apply,
                  child: const Text('Apply Filters'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RecordListItem extends StatelessWidget {
  final AttendanceRecord record;

  const _RecordListItem({required this.record});

  @override
  Widget build(BuildContext context) {
    final subjectProvider = context.read<SubjectProvider>();
    final teacherProvider = context.read<TeacherProvider>();

    final subject = subjectProvider.subjects.firstWhere(
      (s) => s.id == record.subjectId,
      orElse: () => Subject(id: -1, name: 'Unknown', departmentId: -1),
    );
    final teacher = record.teacherId != null
        ? teacherProvider.getTeacherById(record.teacherId!)
        : null;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4.0),
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => RecordDetailsScreen(record: record),
            ),
          );
        },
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
                        ? Colors.green.shade600
                        : record.status == AttendanceStatus.canceled
                        ? Colors.grey.shade600
                        : Colors.red.shade600,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          subject.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          DateFormat.jm().format(record.timestamp),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 16),
              if (teacher != null)
                _InfoChip(icon: Icons.person_outline, text: teacher.name),
              if (record.modality != null && record.modality!.isNotEmpty)
                _InfoChip(icon: Icons.school_outlined, text: record.modality!),
              if (record.objective != null && record.objective!.isNotEmpty)
                _InfoChip(
                  icon: Icons.track_changes_outlined,
                  text: record.objective!,
                  isBlock: true,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool isBlock;

  const _InfoChip({
    required this.icon,
    required this.text,
    this.isBlock = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4.0),
      child: Row(
        crossAxisAlignment: isBlock
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 16, color: Colors.grey.shade700),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
