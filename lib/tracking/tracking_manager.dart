import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/network/api_client.dart';
import 'background_tracking_service.dart';
import 'location_repository.dart';
import 'location_service.dart';
import 'tracking_models.dart';

class TrackingManager extends ChangeNotifier {
  static final TrackingManager instance = TrackingManager();

  static const _disclosureKey = 'ya_tracking_disclosure_seen';

  final LocationService _locationService;
  final BackgroundTrackingService _backgroundService;
  final LocationRepository _repository;
  final ApiClient _client;

  TrackingManager({
    LocationService? locationService,
    BackgroundTrackingService? backgroundService,
    LocationRepository? repository,
    ApiClient? client,
  }) : _locationService = locationService ?? LocationService(),
       _backgroundService = backgroundService ?? BackgroundTrackingService(),
       _repository = repository ?? LocationRepository(client: client),
       _client = client ?? ApiClient.instance;

  bool _isTrackingActive = false;
  String? _activeInspectionId;
  String? _activeFileNo;
  int _pendingSyncCount = 0;
  String? _lastNotice;
  Timer? _syncTimer;
  Timer? _autoStopTimer;

  bool get isTrackingActive => _isTrackingActive;
  String? get activeInspectionId => _activeInspectionId;
  String? get activeFileNo => _activeFileNo;
  int get pendingSyncCount => _pendingSyncCount;
  String? get lastNotice => _lastNotice;

  String _nextEventId(String prefix) =>
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}';

  Future<void> syncCredentials({bool clear = false}) async {
    if (!TrackingFeatureConfig.enabled) return;
    try {
      final token = clear ? null : await _client.tokenStore.getAccessToken();
      final cookie = clear ? null : await _client.tokenStore.getRefreshCookie();
      await _backgroundService.syncAuthTokens(
        baseUrl: _client.baseUrl,
        accessToken: token,
        refreshCookie: cookie,
        clear: clear,
      );
    } catch (_) {}
  }

  Future<void> _showDisclosureIfNeeded(BuildContext? context) async {
    if (context == null || !context.mounted) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_disclosureKey) == true) return;

      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          insetPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.r),
          ),
          title: Text(
            'Live Site Visit Location Tracking',
            style: TextStyle(fontSize: 16.5.sp, fontWeight: FontWeight.w700),
          ),
          content: Text(
            'To verify field inspections, the app collects your GPS location every ~30 seconds from Start Visit until you submit (or up to 12 hours), even when the screen is locked or app is minimized. A persistent notification stays visible while tracking is active.',
            style: TextStyle(fontSize: 13.sp, height: 1.45),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('Got It', style: TextStyle(fontSize: 13.sp)),
            ),
          ],
        ),
      );
      await prefs.setBool(_disclosureKey, true);
    } catch (_) {}
  }

  Future<TrackingPosition?> onStartVisit(
    BuildContext? context, {
    required String inspectionId,
    required String employeeId,
    required String fileNo,
  }) async {
    if (!TrackingFeatureConfig.enabled) return null;
    try {
      await _showDisclosureIfNeeded(context);
      final perm = await _locationService.ensurePermissionsAndGps(
        context != null && context.mounted ? context : null,
      );
      if (!perm.granted) {
        _lastNotice = perm.message;
        notifyListeners();
        return null;
      }

      final pos = await _locationService.getCurrentLocation();
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final autoStopMs =
          nowMs + TrackingFeatureConfig.maxHours * 3600 * 1000;

      final session = TrackingSessionSnapshot(
        inspectionId: inspectionId,
        employeeId: employeeId,
        fileNo: fileNo,
        status: 'ACTIVE',
        startedAtMs: nowMs,
        autoStopAtMs: autoStopMs,
      );
      await _repository.saveSession(session);

      if (pos != null) {
        await _repository.sendStart(
          TrackingPoint(
            eventId: _nextEventId('start'),
            inspectionId: inspectionId,
            employeeId: employeeId,
            latitude: pos.latitude,
            longitude: pos.longitude,
            accuracy: pos.accuracy,
            speed: pos.speed,
            heading: pos.heading,
            capturedAt: pos.capturedAtUtc,
            status: 'START',
          ),
        );
      }

      await syncCredentials();
      await _backgroundService.startService(
        inspectionId: inspectionId,
        employeeId: employeeId,
        fileNo: fileNo,
        baseUrl: _client.baseUrl,
        accessToken: await _client.tokenStore.getAccessToken(),
        refreshCookie: await _client.tokenStore.getRefreshCookie(),
        maxHours: TrackingFeatureConfig.maxHours,
      );

      _isTrackingActive = true;
      _activeInspectionId = inspectionId;
      _activeFileNo = fileNo;
      _lastNotice = null;
      _startTimers(inspectionId, autoStopMs);
      await _refreshPendingCount();
      notifyListeners();

      // Prompt politely for battery optimization exemption when needed
      final ignoring = await _backgroundService.isIgnoringBatteryOptimizations();
      if (!ignoring && context != null && context.mounted) {
        _promptBatteryExemption(context);
      }
      return pos;
    } catch (_) {
      return null;
    }
  }

  Future<TrackingArrivalOutcome?> onArrived(
    BuildContext? context, {
    required String inspectionId,
    required String employeeId,
    double? propertyLat,
    double? propertyLng,
    double geofenceMeters = TrackingFeatureConfig.defaultGeofenceMeters,
  }) async {
    if (!TrackingFeatureConfig.enabled) return null;
    try {
      final pos = await _locationService.getCurrentLocation();
      if (pos == null) return null;

      final outcome = await _repository.sendArrived(
        TrackingPoint(
          eventId: _nextEventId('arrived'),
          inspectionId: inspectionId,
          employeeId: employeeId,
          latitude: pos.latitude,
          longitude: pos.longitude,
          accuracy: pos.accuracy,
          speed: pos.speed,
          heading: pos.heading,
          capturedAt: pos.capturedAtUtc,
          status: 'ARRIVED',
        ),
        propertyLat: propertyLat,
        propertyLng: propertyLng,
        geofenceMeters: geofenceMeters,
      );

      if (outcome.outsideGeofence &&
          outcome.warning != null &&
          context != null &&
          context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(outcome.warning!),
            backgroundColor: const Color(0xFFD97706),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 5),
          ),
        );
      }
      await _refreshPendingCount();
      return outcome;
    } catch (_) {
      return null;
    }
  }

  Future<void> onInspectionStarted({
    required String inspectionId,
    required String employeeId,
  }) async {
    if (!TrackingFeatureConfig.enabled) return;
    try {
      final pos = await _locationService.getCurrentLocation();
      if (pos == null) return;
      await _repository.sendInspection(
        TrackingPoint(
          eventId: _nextEventId('insp'),
          inspectionId: inspectionId,
          employeeId: employeeId,
          latitude: pos.latitude,
          longitude: pos.longitude,
          accuracy: pos.accuracy,
          speed: pos.speed,
          heading: pos.heading,
          capturedAt: pos.capturedAtUtc,
          status: 'INSPECTION',
        ),
      );
      await _refreshPendingCount();
    } catch (_) {}
  }

  Future<TrackingPosition?> onSubmitted({
    required String inspectionId,
    required String employeeId,
    String reason = 'submitted',
  }) async {
    if (!TrackingFeatureConfig.enabled) return null;
    try {
      final pos = await _locationService.getCurrentLocation(
        timeout: const Duration(seconds: 6),
      );
      final stoppedAt = DateTime.now().toUtc().toIso8601String();
      final stopEventId = _nextEventId('stop');

      // Stop GPS collection immediately
      await _backgroundService.stopService(
        reason: reason,
        latitude: pos?.latitude,
        longitude: pos?.longitude,
        accuracy: pos?.accuracy,
        eventId: stopEventId,
      );

      await _repository.saveSession(
        TrackingSessionSnapshot(
          inspectionId: inspectionId,
          employeeId: employeeId,
          fileNo: _activeFileNo ?? '',
          status: 'STOPPED',
          startedAtMs: 0,
          autoStopAtMs: 0,
          stoppedAtIso: stoppedAt,
          stopReason: reason,
        ),
      );

      _syncTimer?.cancel();
      _autoStopTimer?.cancel();
      _isTrackingActive = false;
      if (_activeInspectionId == inspectionId) {
        _activeInspectionId = null;
        _activeFileNo = null;
      }

      // Sync any pending offline batches & send final stop event
      await flushOfflineQueues();
      await _repository.sendStop(
        inspectionId: inspectionId,
        position: pos,
        reason: reason,
        stoppedAtUtc: stoppedAt,
        eventId: stopEventId,
      );
      await _refreshPendingCount();
      notifyListeners();
      return pos;
    } catch (_) {
      return null;
    }
  }

  Future<void> resumeIfActive({
    required String employeeId,
    Set<String>? activeInspectionIds,
  }) async {
    if (!TrackingFeatureConfig.enabled) return;
    try {
      await syncCredentials();
      await flushOfflineQueues();

      final nativeStatus = await _backgroundService.getTrackingStatus();
      final activeId = nativeStatus['activeInspectionId']?.toString();
      final localSession = await _repository.getActiveSession();

      final candidateId = activeId ?? localSession?.inspectionId;
      if (candidateId == null || candidateId.isEmpty) return;

      final autoStopAtMs =
          (nativeStatus['autoStopAtMs'] as num?)?.toInt() ??
          localSession?.autoStopAtMs ??
          0;
      if (autoStopAtMs > 0 &&
          DateTime.now().millisecondsSinceEpoch >= autoStopAtMs) {
        await onSubmitted(
          inspectionId: candidateId,
          employeeId: employeeId,
          reason: 'auto_timeout',
        );
        return;
      }

      // Stop automatically if backend reports the inspection was completed or cancelled
      if (activeInspectionIds != null &&
          !activeInspectionIds.contains(candidateId)) {
        await onSubmitted(
          inspectionId: candidateId,
          employeeId: employeeId,
          reason: 'cancelled',
        );
        return;
      }

      final fileNo =
          nativeStatus['fileNo']?.toString() ?? localSession?.fileNo ?? '';
      await _backgroundService.startService(
        inspectionId: candidateId,
        employeeId: employeeId,
        fileNo: fileNo,
        baseUrl: _client.baseUrl,
        accessToken: await _client.tokenStore.getAccessToken(),
        refreshCookie: await _client.tokenStore.getRefreshCookie(),
        maxHours: TrackingFeatureConfig.maxHours,
      );
      _isTrackingActive = true;
      _activeInspectionId = candidateId;
      _activeFileNo = fileNo;
      if (autoStopAtMs > 0) {
        _startTimers(candidateId, autoStopAtMs);
      }
      await _refreshPendingCount();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> stopAllOnLogout({String? employeeId}) async {
    try {
      final activeId = _activeInspectionId;
      if (activeId != null && employeeId != null) {
        await onSubmitted(
          inspectionId: activeId,
          employeeId: employeeId,
          reason: 'logout',
        );
      } else {
        await _backgroundService.stopService(reason: 'logout');
      }
      await syncCredentials(clear: true);
    } catch (_) {}
  }

  Future<void> flushOfflineQueues() async {
    try {
      await _repository.syncPendingOfflinePoints();
      await _backgroundService.flushNativeQueue();
      await _refreshPendingCount();
    } catch (_) {}
  }

  Future<void> _refreshPendingCount() async {
    final flutterPending = await _repository.getPendingCount();
    final nativeStatus = await _backgroundService.getTrackingStatus();
    final nativePending = (nativeStatus['pendingCount'] as num?)?.toInt() ?? 0;
    _pendingSyncCount = flutterPending + nativePending;
    notifyListeners();
  }

  void _startTimers(String inspectionId, int autoStopMs) {
    _syncTimer?.cancel();
    _syncTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => unawaited(flushOfflineQueues()),
    );

    _autoStopTimer?.cancel();
    final remainingMs = autoStopMs - DateTime.now().millisecondsSinceEpoch;
    if (remainingMs > 0) {
      _autoStopTimer = Timer(
        Duration(milliseconds: remainingMs),
        () {
          unawaited(
            onSubmitted(
              inspectionId: inspectionId,
              employeeId: '',
              reason: 'auto_timeout',
            ),
          );
        },
      );
    }
  }

  Future<void> _promptBatteryExemption(BuildContext context) async {
    try {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          insetPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.r),
          ),
          title: Text(
            'Keep Background Tracking Reliable',
            style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w700),
          ),
          content: Text(
            'On Android devices (OPPO, Vivo, Redmi, Samsung), disabling battery optimization prevents the OS from pausing GPS tracking when the screen is locked.',
            style: TextStyle(fontSize: 13.sp, height: 1.45),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text('Later', style: TextStyle(fontSize: 13.sp)),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text('Allow', style: TextStyle(fontSize: 13.sp)),
            ),
          ],
        ),
      );
      if (proceed == true) {
        await _backgroundService.requestIgnoreBatteryOptimizations();
      }
    } catch (_) {}
  }
}
