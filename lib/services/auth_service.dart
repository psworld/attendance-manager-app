import 'dart:async';
import 'package:attendance_manager_app/models/user.dart';

abstract class AuthService {
  Stream<User?> get onAuthStateChange;
  Future<User?> signInWithEmailPassword(String email, String password);
  Future<User?> signUpWithEmailPassword(String email, String password);
  Future<void> signOut();
  User? get currentUser;
}

class MockAuthService implements AuthService {
  final _authStateController = StreamController<User?>.broadcast();
  User? _currentUser;

  @override
  Stream<User?> get onAuthStateChange => _authStateController.stream;

  @override
  User? get currentUser => _currentUser;

  @override
  Future<User?> signInWithEmailPassword(String email, String password) async {
    await Future.delayed(const Duration(seconds: 1));
    if (email.isNotEmpty && password.isNotEmpty) {
      if (email.toLowerCase() == 'admin@example.com') {
        _currentUser = User(
          id: 'mock_admin_123',
          email: email,
          displayName: 'Admin User',
          role: UserRole.admin,
        );
      } else {
        _currentUser = User(
          id: 'mock_user_456',
          email: email,
          displayName: 'Regular User',
          role: UserRole.user,
        );
      }
      _authStateController.add(_currentUser);
      return _currentUser;
    }
    throw Exception('Invalid credentials');
  }

  @override
  Future<User?> signUpWithEmailPassword(String email, String password) async {
    // In mock, signup is the same as sign-in but always as a regular user
    await Future.delayed(const Duration(seconds: 1));
    if (email.isNotEmpty && password.isNotEmpty) {
        _currentUser = User(
          id: 'mock_user_789',
          email: email,
          displayName: 'New User',
          role: UserRole.user,
        );
      _authStateController.add(_currentUser);
      return _currentUser;
    }
    throw Exception('Sign up failed');
  }

  @override
  Future<void> signOut() async {
    await Future.delayed(const Duration(milliseconds: 500));
    _currentUser = null;
    _authStateController.add(null);
  }

  void dispose() {
    _authStateController.close();
  }
}
