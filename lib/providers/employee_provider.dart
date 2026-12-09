import 'package:flutter/material.dart';

import '../models/employee_model.dart';
import '../services/employee_service.dart';

class EmployeeProvider extends ChangeNotifier {
  final EmployeeService _service;
  List<EmployeeModel> _tasks = [];
  final Map<String, Map<String, Object?>> _inspectionDrafts = {};
  List<ClaimModel> _claims = [];
  List<AlertNotificationModel> _alerts = [];

  String _taskFilter = 'New';
  String _taskSearchQuery = '';
  String _claimsFilter = 'All';
  String _claimsSearchQuery = '';
  String _alertFilter = 'All';
  DateTimeRange? _dateRange;

  EmployeeProvider({EmployeeService? service})
    : _service = service ?? EmployeeService() {
    _tasks = List.from(_service.getInitialTasks());
    _claims = List.from(_service.getInitialClaims());
    _alerts = List.from(_service.getInitialAlerts());
  }

  List<EmployeeModel> get allTasks => _tasks;
  Map<String, Object?>? inspectionDraftFor(String taskId) =>
      _inspectionDrafts[taskId];
  List<ClaimModel> get allClaims => _claims;
  List<AlertNotificationModel> get allAlerts => _alerts;

  String get taskFilter => _taskFilter;
  String get claimsFilter => _claimsFilter;
  String get alertFilter => _alertFilter;
  DateTimeRange? get dateRange => _dateRange;

  int get unreadAlertsCount => _alerts.where((a) => !a.isRead).length;

  bool _isTaskInDateRange(EmployeeModel task) {
    if (_dateRange == null) return true;
    final d = task.parsedDate;
    if (d == null) return true;

    final start = DateTime(
      _dateRange!.start.year,
      _dateRange!.start.month,
      _dateRange!.start.day,
    );
    final end = DateTime(
      _dateRange!.end.year,
      _dateRange!.end.month,
      _dateRange!.end.day,
      23,
      59,
      59,
    );

    return !d.isBefore(start) && !d.isAfter(end);
  }

  List<EmployeeModel> get _dateFilteredTasks =>
      _tasks.where((t) => _isTaskInDateRange(t)).toList();

  int get newCount => _dateFilteredTasks.where((t) => t.status == 'New').length;
  int get acceptedCount =>
      _dateFilteredTasks.where((t) => t.status == 'Accepted').length;
  int get inProgressCount =>
      _dateFilteredTasks.where((t) => t.status == 'In Progress').length;
  int get reworkCount =>
      _dateFilteredTasks.where((t) => t.status == 'Rework').length;
  int get completedCount =>
      _dateFilteredTasks.where((t) => t.status == 'Completed').length;

  List<EmployeeModel> get upcomingSiteVisits => _dateFilteredTasks
      .where((t) => t.status == 'Accepted' || t.status == 'New')
      .toList();

  List<EmployeeModel> get completedTasks =>
      _dateFilteredTasks.where((t) => t.status == 'Completed').toList();

  List<EmployeeModel> get filteredTasks {
    return _dateFilteredTasks.where((t) {
      final matchesFilter =
          _taskFilter == 'All' ||
          t.status.toLowerCase() == _taskFilter.toLowerCase();
      final matchesSearch =
          _taskSearchQuery.isEmpty ||
          t.fileNo.toLowerCase().contains(_taskSearchQuery.toLowerCase()) ||
          t.propertyName.toLowerCase().contains(
            _taskSearchQuery.toLowerCase(),
          ) ||
          t.customerName.toLowerCase().contains(
            _taskSearchQuery.toLowerCase(),
          ) ||
          t.location.toLowerCase().contains(_taskSearchQuery.toLowerCase());
      return matchesFilter && matchesSearch;
    }).toList();
  }

  int get totalClaimsCount => _claims.length;
  int get pendingClaimsCount =>
      _claims.where((c) => c.status.toLowerCase().contains('pending')).length;
  int get approvedClaimsCount =>
      _claims.where((c) => c.status.toLowerCase().contains('approved')).length;

  int get totalClaimedAmount =>
      _claims.fold(0, (sum, c) => sum + c.amountValue.toInt());
  int get pendingClaimedAmount => _claims
      .where((c) => c.status.toLowerCase().contains('pending'))
      .fold(0, (sum, c) => sum + c.amountValue.toInt());
  int get approvedClaimedAmount => _claims
      .where((c) => c.status.toLowerCase().contains('approved'))
      .fold(0, (sum, c) => sum + c.amountValue.toInt());

  List<ClaimModel> get filteredClaims {
    return _claims.where((c) {
      bool matchesFilter = true;
      if (_claimsFilter == 'Pending') {
        matchesFilter = c.status.toLowerCase().contains('pending');
      } else if (_claimsFilter == 'Approved') {
        matchesFilter = c.status.toLowerCase().contains('approved');
      } else if (_claimsFilter == 'Rejected') {
        matchesFilter = c.status.toLowerCase().contains('rejected');
      }

      final matchesSearch =
          _claimsSearchQuery.isEmpty ||
          c.claimNo.toLowerCase().contains(_claimsSearchQuery.toLowerCase()) ||
          c.title.toLowerCase().contains(_claimsSearchQuery.toLowerCase()) ||
          c.category.toLowerCase().contains(_claimsSearchQuery.toLowerCase());
      return matchesFilter && matchesSearch;
    }).toList();
  }

  List<AlertNotificationModel> get filteredAlerts {
    return _alerts.where((a) {
      if (_alertFilter == 'Unread') {
        return !a.isRead;
      }
      return true;
    }).toList();
  }

  void setDateRange(DateTimeRange? range) {
    _dateRange = range;
    notifyListeners();
  }

  void clearDateRange() {
    _dateRange = null;
    notifyListeners();
  }

  void setTaskFilter(String filter) {
    _taskFilter = filter;
    notifyListeners();
  }

  void setTaskSearch(String query) {
    _taskSearchQuery = query;
    notifyListeners();
  }

  void setClaimsFilter(String filter) {
    _claimsFilter = filter;
    notifyListeners();
  }

  void setClaimsSearch(String query) {
    _claimsSearchQuery = query;
    notifyListeners();
  }

  void setAlertFilter(String filter) {
    _alertFilter = filter;
    notifyListeners();
  }

  void markAllAlertsRead() {
    _alerts = _alerts.map((a) => a.copyWith(isRead: true)).toList();
    notifyListeners();
  }

  void markAlertRead(String id) {
    _alerts = _alerts
        .map((a) => a.id == id ? a.copyWith(isRead: true) : a)
        .toList();
    notifyListeners();
  }

  void triggerPushNotification({
    required String title,
    required String description,
    String? fileNo,
  }) {
    final newAlert = AlertNotificationModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      description: description,
      timeAgo: 'Just now',
      isRead: false,
      relatedFileNo: fileNo,
    );
    _alerts.insert(0, newAlert);
    notifyListeners();
  }

  void updateTaskStatus(String id, String newStatus, {DateTime? completedAt}) {
    _tasks = _tasks.map((t) {
      if (t.id == id) {
        return t.copyWith(
          status: newStatus,
          isDraft: newStatus == 'In Progress' ? t.isDraft : false,
          completedAt:
              completedAt ??
              (newStatus == 'Completed'
                  ? (t.completedAt ?? DateTime.now())
                  : t.completedAt),
        );
      }
      return t;
    }).toList();
    notifyListeners();
  }

  void saveTaskDraft(String id, Map<String, Object?> draft) {
    _inspectionDrafts[id] = Map<String, Object?>.from(draft);
    _tasks = _tasks.map((task) {
      if (task.id != id) return task;
      return task.copyWith(
        status: 'In Progress',
        isDraft: true,
        currentStage: task.currentStage < 3 ? 3 : task.currentStage,
      );
    }).toList();
    notifyListeners();
  }

  void completeTask(String id, DateTime completedAt) {
    _inspectionDrafts.remove(id);
    _tasks = _tasks.map((t) {
      if (t.id == id) {
        return t.copyWith(
          currentStage: 4,
          status: 'Completed',
          isDraft: false,
          completedAt: t.completedAt ?? completedAt,
        );
      }
      return t;
    }).toList();
    notifyListeners();
  }

  void advanceTaskStage(String id) {
    _tasks = _tasks.map((t) {
      if (t.id == id) {
        final nextStage = (t.currentStage + 1).clamp(0, 4);
        String newStatus = t.status;
        DateTime? completedTime = t.completedAt;
        if (nextStage == 1) {
          newStatus = 'Accepted';
        } else if (nextStage == 2 || nextStage == 3) {
          newStatus = 'In Progress';
        } else if (nextStage == 4) {
          newStatus = 'Completed';
          completedTime ??= DateTime.now();
        }
        return t.copyWith(
          currentStage: nextStage,
          status: newStatus,
          isDraft: newStatus == 'In Progress' ? t.isDraft : false,
          completedAt: completedTime,
        );
      }
      return t;
    }).toList();
    notifyListeners();
  }

  void addTask(EmployeeModel task) {
    _tasks.insert(0, task);
    notifyListeners();
  }

  void addClaim(ClaimModel claim) {
    _claims.insert(0, claim);
    notifyListeners();
  }
}
