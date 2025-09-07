import 'package:attendance_manager_app/providers/auth_provider.dart';
import 'package:attendance_manager_app/ui/screens/login_screen.dart';
import 'package:attendance_manager_app/ui/screens/main_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    switch (authProvider.status) {
      case AuthStatus.checking:
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      case AuthStatus.loggedIn:
        // When logged in, just show the MainScreen. The providers are
        // now handled by the MaterialApp.builder in main.dart.
        return const MainScreen();
      case AuthStatus.loggedOut:
        return const LoginScreen();
    }
  }
}
