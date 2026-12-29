import 'package:flutter/services.dart';

import 'tracking_models.dart';

class BackgroundTrackingService {
  static const MethodChannel _channel = MethodChannel(
    'com.example.employee/live_tracking',
  );

  Future<void> syncAuthTokens({
    String? baseUrl,
    String? accessToken,
    String? refreshCookie,
    bool clear = false,
  }) async {
    try {
      await _channel.invokeMethod('syncAuthTokens', {
        'baseUrl': baseUrl,
        'accessToken': accessToken,
        'refreshCookie': refreshCookie,
        'clear': clear,
      });
    } catch (_) {}
  }

  Future<bool> startService({
    required String inspectionId,
    required String employeeId,
    required String fileNo,
    required String baseUrl,
    String? accessToken,
    String? refreshCookie,
    int maxHours = TrackingFeatureConfig.maxHours,
  }) async {
    try {
      final ok = await _channel.invokeMethod<bool>('startTrackingService', {
        'inspectionId': inspectionId,
        'employeeId': employeeId,
        'fileNo': fileNo,
        'baseUrl': baseUrl,
        'accessToken': accessToken,
        'refreshCookie': refreshCookie,
        'maxHours': maxHours.toDouble(),
      });
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> stopService({
    required String reason,
    double? latitude,
    double? longitude,
    double? accuracy,
    String? eventId,
  }) async {
    try {
      final ok = await _channel.invokeMethod<bool>('stopTrackingService', {
        'reason': reason,
        'latitude': latitude,
        'longitude': longitude,
        'accuracy': accuracy,
        'eventId': eventId,
      });
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  Future<void> queueNativePoint(TrackingPoint point) async {
    try {
      await _channel.invokeMethod('queueNativePoint', {
        'eventId': point.eventId,
        'inspectionId': point.inspectionId,
        'employeeId': point.employeeId,
        'latitude': point.latitude,
        'longitude': point.longitude,
        'accuracy': point.accuracy,
        'speed': point.speed,
        'heading': point.heading,
        'capturedAt': point.capturedAt,
        'status': point.status,
        'source': point.source,
      });
    } catch (_) {}
  }

  Future<Map<String, dynamic>> flushNativeQueue() async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'flushNativeQueue',
      );
      return res ?? const {};
    } catch (_) {
      return const {};
    }
  }

  Future<Map<String, dynamic>> getTrackingStatus() async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'getTrackingStatus',
      );
      return res ?? const {};
    } catch (_) {
      return const {};
    }
  }

  Future<bool> isIgnoringBatteryOptimizations() async {
    try {
      final res = await _channel.invokeMethod<bool>(
        'isIgnoringBatteryOptimizations',
      );
      return res ?? true;
    } catch (_) {
      return true;
    }
  }

  Future<bool> requestIgnoreBatteryOptimizations() async {
    try {
      final res = await _channel.invokeMethod<bool>(
        'requestIgnoreBatteryOptimizations',
      );
      return res ?? false;
    } catch (_) {
      return false;
    }
  }
}
