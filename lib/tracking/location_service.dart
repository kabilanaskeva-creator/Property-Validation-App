import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

import 'tracking_models.dart';

class LocationPermissionResult {
  final bool granted;
  final bool backgroundGranted;
  final bool gpsEnabled;
  final String? message;

  const LocationPermissionResult({
    required this.granted,
    this.backgroundGranted = false,
    this.gpsEnabled = true,
    this.message,
  });
}

class LocationService {
  Future<LocationPermissionResult> ensurePermissionsAndGps(
    BuildContext? context,
  ) async {
    try {
      // 1. Check whether device GPS / location service is enabled
      var serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (context != null && context.mounted) {
          final openSettings = await _showInfoDialog(
            context,
            title: 'Turn On Location / GPS',
            message:
                'Site visit tracking needs your device GPS enabled to record your visit route. Would you like to open Location settings?',
            actionLabel: 'Open Settings',
          );
          if (openSettings) {
            await Geolocator.openLocationSettings();
            serviceEnabled = await Geolocator.isLocationServiceEnabled();
          }
        }
        if (!serviceEnabled) {
          return const LocationPermissionResult(
            granted: false,
            gpsEnabled: false,
            message:
                'Location services (GPS) are turned off. Visit can continue without live tracking.',
          );
        }
      }

      // 2. Request foreground location permission
      var fgStatus = await Permission.locationWhenInUse.status;
      if (!fgStatus.isGranted) {
        fgStatus = await Permission.locationWhenInUse.request();
      }
      if (!fgStatus.isGranted) {
        if (fgStatus.isPermanentlyDenied &&
            context != null &&
            context.mounted) {
          final openApp = await _showInfoDialog(
            context,
            title: 'Location Permission Needed',
            message:
                'Location permission was denied. Enable Location access in App Settings to share live visit tracking.',
            actionLabel: 'App Settings',
          );
          if (openApp) {
            await openAppSettings();
            fgStatus = await Permission.locationWhenInUse.status;
          }
        }
        if (!fgStatus.isGranted) {
          return const LocationPermissionResult(
            granted: false,
            gpsEnabled: true,
            message: 'Location permission denied. Live tracking stays off.',
          );
        }
      }

      // 3. Request notification permission on Android 13+ for foreground tracking badge
      if (!kIsWeb && Platform.isAndroid) {
        try {
          final notifStatus = await Permission.notification.status;
          if (!notifStatus.isGranted) {
            await Permission.notification.request();
          }
        } catch (_) {}
      }

      // 4. Check background location on Android 10+ (used for lock-screen continuity if needed)
      var bgGranted = true;
      if (!kIsWeb && Platform.isAndroid) {
        try {
          var bgStatus = await Permission.locationAlways.status;
          if (!bgStatus.isGranted && context != null && context.mounted) {
            bgStatus = await Permission.locationAlways.request();
          }
          bgGranted = bgStatus.isGranted;
        } catch (_) {
          bgGranted = false;
        }
      }

      return LocationPermissionResult(
        granted: true,
        backgroundGranted: bgGranted,
        gpsEnabled: true,
      );
    } catch (e) {
      return LocationPermissionResult(
        granted: false,
        message: 'Unable to verify location permission: $e',
      );
    }
  }

  Future<TrackingPosition?> getCurrentLocation({
    Duration timeout = const Duration(seconds: 10),
  }) async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return null;

      final perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return null;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      ).timeout(timeout);

      return TrackingPosition(
        latitude: pos.latitude,
        longitude: pos.longitude,
        accuracy: pos.accuracy,
        speed: pos.speed >= 0 ? pos.speed : null,
        heading: pos.heading >= 0 ? pos.heading : null,
        capturedAtUtc: pos.timestamp.toUtc().toIso8601String(),
      );
    } catch (_) {
      try {
        final last = await Geolocator.getLastKnownPosition();
        if (last != null) {
          return TrackingPosition(
            latitude: last.latitude,
            longitude: last.longitude,
            accuracy: last.accuracy,
            speed: last.speed >= 0 ? last.speed : null,
            heading: last.heading >= 0 ? last.heading : null,
            capturedAtUtc: last.timestamp.toUtc().toIso8601String(),
          );
        }
      } catch (_) {}
      return null;
    }
  }

  Future<bool> _showInfoDialog(
    BuildContext context, {
    required String title,
    required String message,
    required String actionLabel,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        insetPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
        ),
        title: Text(
          title,
          style: TextStyle(fontSize: 16.5.sp, fontWeight: FontWeight.w700),
        ),
        content: Text(
          message,
          style: TextStyle(fontSize: 13.5.sp, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Not Now', style: TextStyle(fontSize: 13.sp)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(actionLabel, style: TextStyle(fontSize: 13.sp)),
          ),
        ],
      ),
    );
    return result == true;
  }
}
