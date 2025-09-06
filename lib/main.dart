import 'package:attendance_manager_app/db/database_helper.dart';
import 'package:attendance_manager_app/providers/planner_provider.dart';
import 'package:attendance_manager_app/repositories/department_repository.dart';
import 'package:attendance_manager_app/repositories/modality_repository.dart';
import 'package:attendance_manager_app/repositories/subject_repository.dart';
import 'package:attendance_manager_app/repositories/teacher_repository.dart';
import 'package:attendance_manager_app/ui/screens/main_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'package:attendance_manager_app/providers/subject_provider.dart';
import 'package:attendance_manager_app/providers/teacher_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    // Change default factory on the web
    databaseFactory = databaseFactoryFfiWeb;
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Repositories act as a bridge between data sources (local/cloud) and the app.
    // Here, we are wiring up the local SQLite implementations.
    final dbHelper = DatabaseHelper.instance;
    final departmentRepository = LocalDepartmentRepository(dbHelper);
    final teacherRepository = LocalTeacherRepository(dbHelper);
    final subjectRepository = LocalSubjectRepository(dbHelper);
    final modalityRepository = LocalModalityRepository(dbHelper);

    return MultiProvider(
      providers: [
        // Providers are now initialized with abstract repositories, not the db helper directly.
        ChangeNotifierProvider(
          create: (_) => SubjectProvider(
            subjectRepository: subjectRepository,
            dbHelper: dbHelper, // Still needed for local records
          )..fetchSubjects(),
        ),
        ChangeNotifierProvider(
          create: (_) => TeacherProvider(
            departmentRepository: departmentRepository,
            teacherRepository: teacherRepository,
            modalityRepository: modalityRepository,
          ),
        ),
        ChangeNotifierProvider(
            create: (_) => PlannerProvider(
                  dbHelper: dbHelper,
                  subjectRepository: subjectRepository,
                  teacherRepository: teacherRepository,
                )),
      ],
      child: MaterialApp(
        title: 'Attendance Tracker',
        debugShowCheckedModeBanner: false,
        themeMode: ThemeMode.system,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.deepPurple,
            surface: const Color(0xFFF8F7FC),
          ),
          cardTheme: const CardThemeData(color: Colors.white, elevation: 2),
        ),
        darkTheme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.deepPurple,
            brightness: Brightness.dark,
          ),
        ),
        home: const MainScreen(),
      ),
    );
  }
}
