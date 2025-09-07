import 'dart:async';
import 'package:attendance_manager_app/db/database_helper.dart';
import 'package:attendance_manager_app/models/user.dart';
import 'package:attendance_manager_app/services/auth_service.dart';
import 'package:flutter/material.dart';

enum AuthStatus { checking, loggedIn, loggedOut }

class AuthProvider extends ChangeNotifier {
  final AuthService _authService;
  StreamSubscription<User?>? _authStateSubscription;

  AuthStatus _status = AuthStatus.checking;
  User? _user;
  DatabaseHelper? _databaseHelper;

  AuthStatus get status => _status;
  User? get user => _user;
  bool get isLoggedIn => _status == AuthStatus.loggedIn;
  DatabaseHelper? get databaseHelper => _databaseHelper;

  AuthProvider(this._authService) {
    _authStateSubscription =
        _authService.onAuthStateChange.listen(_onAuthStateChanged);
    // Try to log in automatically when the app starts.
    _authService.tryAutoLogin();
  }

  Future<void> _onAuthStateChanged(User? user) async {
    if (user == null) {
      _status = AuthStatus.loggedOut;
      _user = null;
      // Close the database connection on logout
      await _databaseHelper?.close();
      _databaseHelper = null;
    } else {
      _status = AuthStatus.loggedIn;
      _user = user;
      // Create a new user-specific database helper on login
      _databaseHelper = DatabaseHelper(userId: user.id);
    }
    notifyListeners();
  }

  Future<void> signIn(String email, String password) async {
    try {
      await _authService.signInWithEmailPassword(email, password);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> signUp(String email, String password) async {
    try {
      await _authService.signUpWithEmailPassword(email, password);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> signOut() async {
    await _authService.signOut();
  }

  @override
  void dispose() {
    _authStateSubscription?.cancel();
    _databaseHelper?.close();
    super.dispose();
  }
}
