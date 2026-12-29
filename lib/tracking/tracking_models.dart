import 'dart:math' as math;

class TrackingFeatureConfig {
  static bool enabled = const bool.fromEnvironment(
    'ENABLE_LIVE_TRACKING',
    defaultValue: true,
  );

  static const int intervalSeconds = 30;
  static const int maxHours = 12;
  static const double defaultGeofenceMeters = 100.0;
}

class TrackingPosition {
  final double latitude;
  final double longitude;
  final double? accuracy;
  final double? speed;
  final double? heading;
  final String capturedAtUtc;

  const TrackingPosition({
    required this.latitude,
    required this.longitude,
    this.accuracy,
    this.speed,
    this.heading,
    required this.capturedAtUtc,
  });

  static double? distanceMetersBetween(
    double? lat1,
    double? lng1,
    double? lat2,
    double? lng2,
  ) {
    if (lat1 == null || lng1 == null || lat2 == null || lng2 == null) {
      return null;
    }
    const r = 6371000.0;
    final dLat = (lat2 - lat1) * math.pi / 180.0;
    final dLng = (lng2 - lng1) * math.pi / 180.0;
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180.0) *
            math.cos(lat2 * math.pi / 180.0) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }
}

class TrackingPoint {
  final String eventId;
  final String inspectionId;
  final String employeeId;
  final double latitude;
  final double longitude;
  final double? accuracy;
  final double? speed;
  final double? heading;
  final String capturedAt;
  final String status; // 'START', 'ACTIVE', 'ARRIVED', 'INSPECTION', 'STOPPED'
  final String source;

  const TrackingPoint({
    required this.eventId,
    required this.inspectionId,
    required this.employeeId,
    required this.latitude,
    required this.longitude,
    this.accuracy,
    this.speed,
    this.heading,
    required this.capturedAt,
    required this.status,
    this.source = 'flutter_gps',
  });

  Map<String, dynamic> toApiPayload() => {
    'eventId': eventId,
    'inspectionId': inspectionId,
    'latitude': latitude,
    'longitude': longitude,
    if (accuracy != null) 'accuracy': accuracy,
    if (speed != null) 'speed': speed,
    if (heading != null) 'heading': heading,
    'capturedAt': capturedAt,
    'source': source,
  };

  Map<String, Object?> toDbRow() => {
    'event_id': eventId,
    'inspection_id': inspectionId,
    'employee_id': employeeId,
    'latitude': latitude,
    'longitude': longitude,
    'accuracy': accuracy,
    'speed': speed,
    'heading': heading,
    'captured_at': capturedAt,
    'status': status,
    'source': source,
    'synced': 0,
  };

  factory TrackingPoint.fromDbRow(Map<String, Object?> row) {
    return TrackingPoint(
      eventId: (row['event_id'] ?? '').toString(),
      inspectionId: (row['inspection_id'] ?? '').toString(),
      employeeId: (row['employee_id'] ?? '').toString(),
      latitude: (row['latitude'] as num).toDouble(),
      longitude: (row['longitude'] as num).toDouble(),
      accuracy: (row['accuracy'] as num?)?.toDouble(),
      speed: (row['speed'] as num?)?.toDouble(),
      heading: (row['heading'] as num?)?.toDouble(),
      capturedAt: (row['captured_at'] ?? '').toString(),
      status: (row['status'] ?? 'ACTIVE').toString(),
      source: (row['source'] ?? 'flutter_gps').toString(),
    );
  }
}

class TrackingArrivalOutcome {
  final double? distanceMeters;
  final double geofenceMeters;
  final bool outsideGeofence;
  final String? warning;

  const TrackingArrivalOutcome({
    this.distanceMeters,
    required this.geofenceMeters,
    required this.outsideGeofence,
    this.warning,
  });
}

class TrackingSessionSnapshot {
  final String inspectionId;
  final String employeeId;
  final String fileNo;
  final String status; // 'ACTIVE', 'STOPPED'
  final int startedAtMs;
  final int autoStopAtMs;
  final String? stoppedAtIso;
  final String? stopReason;

  const TrackingSessionSnapshot({
    required this.inspectionId,
    required this.employeeId,
    required this.fileNo,
    required this.status,
    required this.startedAtMs,
    required this.autoStopAtMs,
    this.stoppedAtIso,
    this.stopReason,
  });

  bool get isActive => status == 'ACTIVE';
}
