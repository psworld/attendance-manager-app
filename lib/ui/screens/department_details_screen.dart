import 'package:attendance_manager_app/models/department.dart';
import 'package:attendance_manager_app/models/subject.dart';
import 'package:attendance_manager_app/models/teacher.dart';
import 'package:attendance_manager_app/providers/subject_provider.dart';
import 'package:attendance_manager_app/providers/teacher_provider.dart';
import 'package:attendance_manager_app/ui/screens/teacher_details_screen.dart';
import 'package:attendance_manager_app/ui/widgets/add_edit_subject_dialog.dart';
import 'package:attendance_manager_app/ui/widgets/add_edit_teacher_dialog.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class DepartmentDetailsScreen extends StatefulWidget {
  final Department department;

  const DepartmentDetailsScreen({super.key, required this.department});

  @override
  State<DepartmentDetailsScreen> createState() =>
      _DepartmentDetailsScreenState();
}

class _DepartmentDetailsScreenState extends State<DepartmentDetailsScreen>
    with SingleTickerProviderStateMixin {
  late Future<void> _dataFuture;
  late TabController _tabController;
  List<Teacher> _teachers = [];
  List<Subject> _subjects = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _dataFuture = _fetchData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchData() async {
    if (!mounted) return;

    final teacherProvider = context.read<TeacherProvider>();
    final subjectProvider = context.read<SubjectProvider>();

    final teachers =
        await teacherProvider.getTeachersForDepartment(widget.department.id!);
    final subjects =
        await subjectProvider.getSubjectsForDepartment(widget.department.id!);

    if (mounted) {
      setState(() {
        _teachers = teachers;
        _subjects = subjects;
      });
    }
  }

  void _showTeacherActions(BuildContext context, Teacher teacher) {
    showModalBottomSheet(
      context: context,
      builder: (_) => Wrap(
        children: <Widget>[
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: const Text('Edit'),
            onTap: () {
              Navigator.pop(context); // Dismiss bottom sheet
              showDialog(
                      context: context,
                      builder: (_) => AddEditTeacherDialog(teacher: teacher))
                  .then((_) => _fetchData()); // Refresh data after edit
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline),
            title: const Text('Delete'),
            onTap: () {
              Navigator.pop(context); // Dismiss bottom sheet
              _confirmDeleteTeacher(context, teacher);
            },
          ),
        ],
      ),
    );
  }

  void _confirmDeleteTeacher(BuildContext context, Teacher teacher) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Teacher?'),
        content: Text(
            'Are you sure you want to delete "${teacher.name}"? Their records will be kept but unassigned from this teacher.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel')),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<TeacherProvider>().deleteTeacher(teacher.id!);
      _fetchData(); // Refresh list
    }
  }

  void _showSubjectActions(BuildContext context, Subject subject) {
    showModalBottomSheet(
      context: context,
      builder: (_) => Wrap(
        children: <Widget>[
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: const Text('Edit'),
            onTap: () {
              Navigator.pop(context); // Dismiss bottom sheet
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                builder: (_) => AddEditSubjectDialog(subject: subject),
              ).then((_) => _fetchData()); // Refresh data after edit
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline),
            title: const Text('Delete'),
            onTap: () {
              Navigator.pop(context); // Dismiss bottom sheet
              _confirmDeleteSubject(context, subject);
            },
          ),
        ],
      ),
    );
  }

  void _confirmDeleteSubject(BuildContext context, Subject subject) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Subject?'),
        content: Text(
            'Are you sure you want to delete "${subject.name}"? This will also delete all associated attendance records and schedule entries. This action cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel')),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<SubjectProvider>().deleteSubject(subject.id!);
      _fetchData(); // Refresh list
    }
  }

  Widget _buildTeachersTab() {
    if (_teachers.isEmpty) {
      return const Center(
          child:
              Text('No teachers found in this department.\nTap + to add one.'));
    }
    return ListView.builder(
      padding:
          const EdgeInsets.symmetric(horizontal: 8, vertical: 8).copyWith(bottom: 80),
      itemCount: _teachers.length,
      itemBuilder: (context, index) {
        final teacher = _teachers[index];
        return Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => TeacherDetailsScreen(teacher: teacher),
                ),
              ).then((_) => _fetchData());
            },
            onLongPress: () => _showTeacherActions(context, teacher),
            child: ListTile(
              leading: CircleAvatar(
                child: Icon(Icons.person_outline),
              ),
              title: Text(teacher.name, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(teacher.designation?.isNotEmpty == true
                  ? teacher.designation!
                  : 'No designation'),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSubjectsTab() {
    if (_subjects.isEmpty) {
      return const Center(
          child:
              Text('No subjects found in this department.\nTap + to add one.'));
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 80), // Space for FAB
      itemCount: _subjects.length,
      itemBuilder: (context, index) {
        final subject = _subjects[index];
        return ListTile(
          title: Text(subject.name),
          onLongPress: () => _showSubjectActions(context, subject),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.department.name),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.person_outline), text: 'Teachers'),
            Tab(icon: Icon(Icons.book_outlined), text: 'Subjects'),
          ],
        ),
      ),
      body: FutureBuilder(
        future: _dataFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          return TabBarView(
            controller: _tabController,
            children: [
              _buildTeachersTab(),
              _buildSubjectsTab(),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          if (_tabController.index == 0) {
            // Teachers tab
            showDialog(
              context: context,
              builder: (_) => AddEditTeacherDialog(
                initialDepartmentId: widget.department.id,
              ),
            ).then((_) => _fetchData());
          } else {
            // Subjects tab
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              builder: (_) => AddEditSubjectDialog(
                initialDepartmentId: widget.department.id,
              ),
            ).then((_) => _fetchData());
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
