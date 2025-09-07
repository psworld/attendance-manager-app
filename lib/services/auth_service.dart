import 'dart:async';
import 'dart:convert';

import 'package:attendance_manager_app/models/user.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class AuthService {
  Stream<User?> get onAuthStateChange;
  Future<User?> signInWithEmailPassword(String email, String password);
  Future<User?> signUpWithEmailPassword(String email, String password);
  Future<void> signOut();
  Future<void> tryAutoLogin();
  User? get currentUser;
}

class MockAuthService implements AuthService {
  final _authStateController = StreamController<User?>.broadcast();
  User? _currentUser;
  static const String _userSessionKey = 'user_session';

  @override
  Stream<User?> get onAuthStateChange => _authStateController.stream;

  @override
  User? get currentUser => _currentUser;

  Future<void> _saveUserSession(User user) async {
    final prefs = await SharedPreferences.getInstance();
    final userData = {
      'id': user.id,
      'email': user.email,
      'displayName': user.displayName,
      'role': user.role.name,
    };
    await prefs.setString(_userSessionKey, jsonEncode(userData));
  }

  Future<void> _clearUserSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userSessionKey);
  }

  @override
  Future<void> tryAutoLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final userDataString = prefs.getString(_userSessionKey);
    if (userDataString != null) {
      try {
        final userData = jsonDecode(userDataString) as Map<String, dynamic>;
        _currentUser = User(
          id: userData['id'],
          email: userData['email'],
          displayName: userData['displayName'],
          role: UserRole.values.firstWhere((e) => e.name == userData['role']),
        );
        _authStateController.add(_currentUser);
      } catch (e) {
        // Handle potential parsing errors by clearing the invalid session
        await _clearUserSession();
        _currentUser = null;
        _authStateController.add(null);
      }
    } else {
      // **FIX**: If no session is found, explicitly signal that the user is logged out.
      _authStateController.add(null);
    }
  }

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
      await _saveUserSession(_currentUser!);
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
      await _saveUserSession(_currentUser!);
      _authStateController.add(_currentUser);
      return _currentUser;
    }
    throw Exception('Sign up failed');
  }

  @override
  Future<void> signOut() async {
    await Future.delayed(const Duration(milliseconds: 500));
    await _clearUserSession();
    _currentUser = null;
    _authStateController.add(null);
  }

  void dispose() {
    _authStateController.close();
  }
}
