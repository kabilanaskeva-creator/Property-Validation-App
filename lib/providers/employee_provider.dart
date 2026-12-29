import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../core/network/api_client.dart';
import '../models/employee_model.dart';
import '../services/employee_service.dart';
import '../tracking/tracking_manager.dart';

class EmployeeProvider extends ChangeNotifier {
  final EmployeeService _service;
  List<EmployeeModel> _tasks = [];
  final Map<String, Map<String, Object?>> _inspectionDrafts = {};
  List<ClaimModel> _claims = [];
  List<AlertNotificationModel> _alerts = [];
  List<Map<String, dynamic>> _visitLogRows = [];

  bool _useLiveBackend = false;
  bool _isSyncing = false;
  String? _lastError;
  String? _currentUserId;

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

  EmployeeService get service => _service;
  bool get useLiveBackend => _useLiveBackend;
  bool get isSyncing => _isSyncing;
  String? get currentUserId => _currentUserId;
  String? get lastError => _lastError;
  List<Map<String, dynamic>> get visitLogRows => _visitLogRows;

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

  Future<bool> syncAll({String? currentUserId}) async {
    if (currentUserId != null && currentUserId.isNotEmpty) {
      _currentUserId = currentUserId;
    }
    _useLiveBackend = true;
    _isSyncing = true;
    _lastError = null;
    notifyListeners();

    try {
      try {
        await _service.fetchWorkspace();
      } catch (_) {
        // Non-fatal: workspace dropdown/bank enrichment still degrades cleanly.
      }

      final results = await Future.wait([
        _service.fetchMyVisits(),
        _service.fetchClaims(),
        _service.fetchNotifications(currentUserId: currentUserId),
      ]);

      final visitsPage = results[0] as SiteVisitsPage;
      final claimsPage = results[1] as ExpenseClaimsPage;
      final alertsPage = results[2] as NotificationsPage;

      _tasks = visitsPage.tasks;
      for (final t in _tasks) {
        if (t.serverDraft != null && !_inspectionDrafts.containsKey(t.id)) {
          _inspectionDrafts[t.id] = _draftFromServerPayload(t.serverDraft!);
        }
      }
      _claims = claimsPage.claims;
      _alerts = alertsPage.alerts;

      try {
        _visitLogRows = await _service.fetchMyVisitLog();
      } catch (_) {}

      final empId = currentUserId ?? _currentUserId ?? '';
      if (empId.isNotEmpty) {
        final activeIds = _tasks
            .where((t) => t.status != 'Completed' && t.status != 'Cancelled')
            .map((t) => t.id)
            .toSet();
        unawaited(
          TrackingManager.instance.resumeIfActive(
            employeeId: empId,
            activeInspectionIds: activeIds,
          ),
        );
      }

      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      return false;
    } catch (e) {
      _lastError = e.toString();
      return false;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<EmployeeModel?> refreshTaskDetail(String assignmentId) async {
    if (!_useLiveBackend) return null;
    try {
      final detailed = await _service.fetchAssignmentFile(assignmentId);
      if (detailed != null) {
        _tasks = _tasks
            .map((t) => t.id == assignmentId ? detailed : t)
            .toList();
        if (detailed.serverDraft != null &&
            !_inspectionDrafts.containsKey(detailed.id)) {
          _inspectionDrafts[detailed.id] = _draftFromServerPayload(
            detailed.serverDraft!,
          );
        }
        notifyListeners();
      }
      return detailed;
    } catch (_) {
      return null;
    }
  }

  Future<String?> acceptTaskOnBackend(String assignmentId) async {
    if (!_useLiveBackend) {
      advanceTaskStage(assignmentId);
      return null;
    }
    try {
      await _service.acceptTask(assignmentId);
      _tasks = _tasks.map((t) {
        if (t.id != assignmentId) return t;
        return t.copyWith(currentStage: 1, status: 'Accepted');
      }).toList();
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> recordVisitStepOnBackend(
    String assignmentId, {
    required String step,
    Map<String, dynamic>? location,
  }) async {
    if (!_useLiveBackend) {
      advanceTaskStage(assignmentId);
      return null;
    }
    try {
      await _service.recordVisitStep(
        assignmentId: assignmentId,
        step: step,
        location: location,
      );
      final targetStage = (step == 'arrived' || step == 'inspecting') ? 3 : 2;
      _tasks = _tasks.map((t) {
        if (t.id != assignmentId) return t;
        return t.copyWith(
          status: 'In Progress',
          step: step,
          currentStage: targetStage,
        );
      }).toList();
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> saveTaskDraftToBackend(
    String assignmentId,
    Map<String, Object?> draft, {
    required Map<String, dynamic> backendForm,
    required List<Map<String, dynamic>> rawAttachments,
  }) async {
    saveTaskDraft(assignmentId, draft);
    if (!_useLiveBackend) return null;
    try {
      final uploaded = await _uploadPendingAttachments(rawAttachments);
      await _service.saveInspectionDraft(
        assignmentId: assignmentId,
        form: backendForm,
        attachments: uploaded,
      );
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> submitInspectionToBackend(
    String assignmentId, {
    required Map<String, dynamic> backendForm,
    required List<Map<String, dynamic>> rawAttachments,
    required DateTime completedAt,
    Map<String, dynamic>? location,
  }) async {
    if (!_useLiveBackend) {
      completeTask(assignmentId, completedAt);
      return null;
    }
    try {
      final uploaded = await _uploadPendingAttachments(rawAttachments);
      await _service.submitInspection(
        assignmentId: assignmentId,
        form: backendForm,
        attachments: uploaded,
        location: location,
      );
      completeTask(assignmentId, completedAt);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<List<Map<String, dynamic>>> _uploadPendingAttachments(
    List<Map<String, dynamic>> rawAttachments,
  ) async {
    final result = <Map<String, dynamic>>[];
    for (final att in rawAttachments) {
      final copy = Map<String, dynamic>.from(att);
      final existingUrl = copy['url']?.toString() ?? '';
      final localPath = copy['filePath']?.toString() ?? '';
      final category = (copy['category'] ?? 'evidence').toString();
      if (existingUrl.isEmpty &&
          localPath.isNotEmpty &&
          File(localPath).existsSync()) {
        final uploaded = await _service.uploadLocalFile(
          filePath: localPath,
          category: category,
        );
        if (uploaded != null) {
          copy['id'] = uploaded['id'] ?? copy['id'];
          copy['url'] = uploaded['url'];
          copy['storageKey'] = uploaded['storageKey'];
          copy['mime'] = uploaded['mime'];
          copy['sizeBytes'] = uploaded['size'];
        }
      }
      result.add(copy);
    }
    return result;
  }

  Future<String?> submitExpenseClaimToBackend({
    required ClaimModel claim,
  }) async {
    if (!_useLiveBackend) {
      addClaim(claim);
      return null;
    }
    try {
      Map<String, dynamic>? proof;
      final path = claim.receiptFilePath;
      if (path != null && path.isNotEmpty && File(path).existsSync()) {
        proof = await _service.uploadLocalFile(
          filePath: path,
          category: 'expense_proof',
        );
      } else if (claim.hasReceiptProof && claim.receiptFileName != null) {
        proof = {'name': claim.receiptFileName};
      }

      await _service.createExpenseClaim(
        type: claim.category,
        amount: claim.amountValue,
        expenseDate: _toIsoDate(claim.date),
        description: claim.title,
        proof: proof,
      );

      final claimsPage = await _service.fetchClaims();
      _claims = claimsPage.claims;
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<Map<String, dynamic>> reverseGeocode(double lat, double lng) async {
    if (!_useLiveBackend) return const {};
    try {
      return await _service.reverseGeocode(lat, lng);
    } catch (_) {
      return const {};
    }
  }

  String _toIsoDate(String input) {
    final parsed = DateTime.tryParse(input);
    if (parsed != null) return parsed.toIso8601String().substring(0, 10);
    try {
      final parts = input.trim().split(' ');
      if (parts.length >= 3) {
        final day = int.parse(parts[0]).toString().padLeft(2, '0');
        const months = {
          'Jan': '01',
          'Feb': '02',
          'Mar': '03',
          'Apr': '04',
          'May': '05',
          'Jun': '06',
          'Jul': '07',
          'Aug': '08',
          'Sep': '09',
          'Oct': '10',
          'Nov': '11',
          'Dec': '12',
        };
        final mm = months[parts[1]] ?? '01';
        final yyyy = parts[2];
        return '$yyyy-$mm-$day';
      }
    } catch (_) {}
    return DateTime.now().toIso8601String().substring(0, 10);
  }

  Map<String, Object?> _draftFromServerPayload(Map<String, dynamic> server) {
    final form = server['form'] is Map
        ? Map<String, dynamic>.from(server['form'] as Map)
        : const <String, dynamic>{};
    final attachments = server['attachments'] is List
        ? server['attachments'] as List
        : const <dynamic>[];

    // If our rich mobile draft snapshot was preserved inside form['_appDraft'], prefer it
    if (form['_appDraft'] is Map) {
      return Map<String, Object?>.from(form['_appDraft'] as Map);
    }

    // Otherwise reconstruct compatible fields from standard siteTemplate.js keys
    return <String, Object?>{
      'siteVisitedBy': form['siteVisitedBy']?.toString() ?? '',
      'dateTime': form['inspectionDate']?.toString() ?? '',
      'bankBranch': form['bankBranch']?.toString() ?? '',
      'loanAmount': form['loanAmount']?.toString() ?? '',
      'ownerName': form['ownerName']?.toString() ?? '',
      'phoneAndAddress': form['ownerPhoneAddress']?.toString() ?? '',
      'personMet': form['personMet']?.toString() ?? '',
      'relationWithApplicant': form['personMetRelation']?.toString() ?? '',
      'propertyAddress': form['propertyAddress']?.toString() ?? '',
      'gpsLatitude': form['gpsLat']?.toString() ?? '',
      'gpsLongitude': form['gpsLong']?.toString() ?? '',
      'loanType': form['loanType']?.toString(),
      'surroundingArea': form['surroundings']?.toString(),
      'roadWidth': form['roadWidth']?.toString() ?? '',
      'roadType': form['roadType']?.toString(),
      'landRate': form['marketRateObserved']?.toString() ?? '',
      'propertyType': form['propertyType']?.toString(),
      'propertyTypeOther': form['propertyTypeOther']?.toString() ?? '',
      'rentAmount': form['rentAmount']?.toString() ?? '',
      'amenityDetails': form['amenitiesDetails']?.toString() ?? '',
      'plotArea': form['plotArea']?.toString() ?? '',
      'builtUpArea': form['builtUpArea']?.toString() ?? '',
      'remarksIfAny': form['remarks']?.toString() ?? '',
      'propertyObservations': form['observations']?.toString() ?? '',
      'valuationObservations': form['valuationObservations']?.toString() ?? '',
      if (form['amenities'] is List)
        'selectedAmenities': List<String>.from(
          (form['amenities'] as List).map((e) => e.toString()),
        ),
      if (attachments.isNotEmpty)
        'evidence': attachments
            .whereType<Map>()
            .map(
              (a) => <String, Object?>{
                'id': (a['id'] ?? '').toString(),
                'name': (a['name'] ?? 'attachment').toString(),
                'type': (a['category'] ?? a['type'] ?? 'Photo').toString(),
                'size': (a['sizeLabel'] ?? '').toString(),
                'time': (a['time'] ?? '').toString(),
                'filePath': a['filePath']?.toString(),
                'url': a['url']?.toString(),
              },
            )
            .toList(),
    };
  }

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

  Future<void> markAllAlertsRead() async {
    _alerts = _alerts.map((a) => a.copyWith(isRead: true)).toList();
    notifyListeners();
    if (_useLiveBackend) {
      try {
        await _service.markNotificationsRead(all: true);
      } catch (_) {}
    }
  }

  Future<void> markAlertRead(String id) async {
    _alerts = _alerts
        .map((a) => a.id == id ? a.copyWith(isRead: true) : a)
        .toList();
    notifyListeners();
    if (_useLiveBackend) {
      try {
        await _service.markNotificationsRead(ids: [id]);
      } catch (_) {}
    }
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
