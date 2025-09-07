import 'package:attendance_manager_app/db/database_helper.dart';
import 'package:attendance_manager_app/models/attendance_record.dart';
import 'package:flutter/material.dart';

const int _pageSize = 15;

class RecordBrowserProvider extends ChangeNotifier {
  final DatabaseHelper? _dbHelper;

  List<AttendanceRecord> _records = [];
  bool _isLoading = false;
  bool _hasMore = true;

  // Filter states
  DateTime? _startDate;
  DateTime? _endDate;
  int? _subjectId;
  int? _teacherId;
  AttendanceStatus? _status;

  List<AttendanceRecord> get records => _records;
  bool get isLoading => _isLoading;
  bool get hasMore => _hasMore;

  DateTime? get startDate => _startDate;
  DateTime? get endDate => _endDate;
  int? get subjectId => _subjectId;
  int? get teacherId => _teacherId;
  AttendanceStatus? get status => _status;

  RecordBrowserProvider(this._dbHelper) {
    if (_dbHelper != null) {
      loadInitialRecords();
    }
  }

  Future<void> loadInitialRecords() async {
    _records = [];
    _hasMore = true;
    notifyListeners(); // Show initial loading spinner
    await loadMoreRecords();
  }

  Future<void> loadMoreRecords() async {
    if (_isLoading || !_hasMore || _dbHelper == null) return;

    _isLoading = true;
    notifyListeners();

    try {
      final newRecords = await _dbHelper!.getPaginatedFilteredRecords(
        offset: _records.length,
        limit: _pageSize,
        startDate: _startDate,
        endDate: _endDate,
        subjectId: _subjectId,
        teacherId: _teacherId,
        status: _status,
      );

      if (newRecords.length < _pageSize) {
        // If we received fewer records than we asked for, we've reached the end.
        _hasMore = false;
      }

      _records.addAll(newRecords);
      
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> applyFilters({
    DateTime? startDate,
    DateTime? endDate,
    int? subjectId,
    int? teacherId,
    AttendanceStatus? status,
  }) async {
    _startDate = startDate;
    _endDate = endDate;
    _subjectId = subjectId;
    _teacherId = teacherId;
    _status = status;

    notifyListeners(); // Update UI to show filter chips immediately
    await loadInitialRecords();
  }

  void clearFilters() {
    _startDate = null;
    _endDate = null;
    _subjectId = null;
    _teacherId = null;
    _status = null;
    notifyListeners(); // Update UI to remove filter chips immediately
    loadInitialRecords();
  }

  Future<void> refresh() async {
    await loadInitialRecords();
  }
}
