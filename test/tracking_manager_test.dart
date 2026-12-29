import 'dart:convert';

import 'package:employee/core/network/api_client.dart';
import 'package:employee/tracking/background_tracking_service.dart';
import 'package:employee/tracking/location_repository.dart';
import 'package:employee/tracking/location_service.dart';
import 'package:employee/tracking/tracking_manager.dart';
import 'package:employee/tracking/tracking_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _FakeLocationService extends LocationService {
  bool granted = true;
  TrackingPosition? currentPos = const TrackingPosition(
    latitude: 11.01,
    longitude: 76.95,
    accuracy: 8.0,
    capturedAtUtc: '2026-12-26T10:00:00.000Z',
  );

  @override
  Future<LocationPermissionResult> ensurePermissionsAndGps(
    BuildContext? context,
  ) async {
    return LocationPermissionResult(granted: granted, backgroundGranted: granted);
  }

  @override
  Future<TrackingPosition?> getCurrentLocation({
    Duration timeout = const Duration(seconds: 10),
  }) async {
    return currentPos;
  }
}

class _FakeBackgroundService extends BackgroundTrackingService {
  bool started = false;
  bool stopped = false;
  String? activeInspectionId;

  @override
  Future<void> syncAuthTokens({
    String? baseUrl,
    String? accessToken,
    String? refreshCookie,
    bool clear = false,
  }) async {}

  @override
  Future<bool> startService({
    required String inspectionId,
    required String employeeId,
    required String fileNo,
    required String baseUrl,
    String? accessToken,
    String? refreshCookie,
    int maxHours = 12,
  }) async {
    started = true;
    activeInspectionId = inspectionId;
    return true;
  }

  @override
  Future<bool> stopService({
    required String reason,
    double? latitude,
    double? longitude,
    double? accuracy,
    String? eventId,
  }) async {
    stopped = true;
    activeInspectionId = null;
    return true;
  }

  @override
  Future<bool> isIgnoringBatteryOptimizations() async => true;

  @override
  Future<Map<String, dynamic>> getTrackingStatus() async => {
    'isRunning': started && !stopped,
    'activeInspectionId': activeInspectionId,
    'pendingCount': 0,
  };
}

void main() {
  test('TrackingManager runs Start Visit -> Arrived (geofence) -> Inspection -> Submit stop', () async {
    final calledEndpoints = <String>[];
    final tokenStore = InMemoryTokenStore();
    await tokenStore.setAccessToken('tok_eng_1');

    final mockHttp = MockClient((request) async {
      calledEndpoints.add('${request.method} ${request.url.path}');
      if (request.url.path == '/api/tracking/arrived') {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'distanceMeters': 240,
              'geofenceMeters': 100,
              'outsideGeofence': true,
              'warning': 'You are 240m away from the assigned property.',
            },
          }),
          200,
        );
      }
      return http.Response(
        jsonEncode({'success': true, 'data': {'ok': true}}),
        200,
      );
    });

    final client = ApiClient(
      httpClient: mockHttp,
      tokenStore: tokenStore,
      baseUrlOverride: 'http://192.168.1.38:2030/api/v1',
    );
    final bg = _FakeBackgroundService();
    final loc = _FakeLocationService();
    final repo = LocationRepository(client: client);
    final manager = TrackingManager(
      locationService: loc,
      backgroundService: bg,
      repository: repo,
      client: client,
    );

    final startPos = await manager.onStartVisit(
      null,
      inspectionId: 'asg_1',
      employeeId: 'usr_eng_1',
      fileNo: 'VAL/2026/0104',
    );
    expect(startPos?.latitude, 11.01);
    expect(manager.isTrackingActive, isTrue);
    expect(bg.started, isTrue);

    final arrival = await manager.onArrived(
      null,
      inspectionId: 'asg_1',
      employeeId: 'usr_eng_1',
      propertyLat: 11.0,
      propertyLng: 76.94,
    );
    expect(arrival?.outsideGeofence, isTrue);
    expect(arrival?.distanceMeters, 240);

    await manager.onInspectionStarted(
      inspectionId: 'asg_1',
      employeeId: 'usr_eng_1',
    );

    await manager.onSubmitted(
      inspectionId: 'asg_1',
      employeeId: 'usr_eng_1',
    );
    expect(manager.isTrackingActive, isFalse);
    expect(bg.stopped, isTrue);
    expect(calledEndpoints, contains('POST /api/tracking/start'));
    expect(calledEndpoints, contains('POST /api/tracking/arrived'));
    expect(calledEndpoints, contains('POST /api/tracking/inspection'));
    expect(calledEndpoints, contains('POST /api/tracking/stop'));
  });

  test('TrackingManager computes local geofence warning when offline', () {
    final dist = TrackingPosition.distanceMetersBetween(11.01, 76.95, 11.02, 76.96);
    expect(dist, isNotNull);
    expect(dist!, greaterThan(100.0));
  });
}
