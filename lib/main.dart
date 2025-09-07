import 'package:attendance_manager_app/providers/auth_provider.dart';
import 'package:attendance_manager_app/providers/planner_provider.dart';
import 'package:attendance_manager_app/providers/record_browser_provider.dart';
import 'package:attendance_manager_app/repositories/department_repository.dart';
import 'package:attendance_manager_app/repositories/modality_repository.dart';
import 'package:attendance_manager_app/repositories/subject_repository.dart';
import 'package:attendance_manager_app/repositories/teacher_repository.dart';
import 'package:attendance_manager_app/services/auth_service.dart';
import 'package:attendance_manager_app/ui/screens/auth_gate.dart';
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
    databaseFactory = databaseFactoryFfiWeb;
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = MockAuthService();

    return ChangeNotifierProvider(
      create: (_) => AuthProvider(authService),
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
        // Use the builder to wrap all routes with data providers when logged in.
        builder: (context, child) {
          final authProvider = context.watch<AuthProvider>();

          // Only provide the data-related providers if the user is logged in
          // and the database helper has been initialized.
          if (authProvider.isLoggedIn && authProvider.databaseHelper != null) {
            final dbHelper = authProvider.databaseHelper!;

            // Create repositories once, since they depend on dbHelper
            final departmentRepository = LocalDepartmentRepository(dbHelper);
            final teacherRepository = LocalTeacherRepository(dbHelper);
            final subjectRepository = LocalSubjectRepository(dbHelper);
            final modalityRepository = LocalModalityRepository(dbHelper);

            return MultiProvider(
              providers: [
                ChangeNotifierProvider(
                  create: (_) => SubjectProvider(
                    subjectRepository: subjectRepository,
                    dbHelper: dbHelper,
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
                  ),
                ),
                 ChangeNotifierProvider(
                  create: (_) => RecordBrowserProvider(dbHelper),
                ),
              ],
              child: child!, // child is the widget from the navigator
            );
          }

          // If not logged in, just show the page (e.g., LoginScreen)
          return child!;
        },
        home: const AuthGate(),
      ),
    );
  }
}
