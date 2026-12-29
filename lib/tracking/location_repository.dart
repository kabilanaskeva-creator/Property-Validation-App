import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../core/network/api_client.dart';
import 'tracking_models.dart';

class LocationRepository {
  static const _dbName = 'inspection_tracking_flutter.db';
  static const _tablePoints = 'offline_locations';
  static const _tableSession = 'tracking_sessions';

  final ApiClient _client;
  Database? _db;

  LocationRepository({ApiClient? client})
    : _client = client ?? ApiClient.instance;

  Future<Database?> _database() async {
    if (_db != null) return _db;
    try {
      final dir = await getDatabasesPath();
      final dbPath = p.join(dir, _dbName);
      _db = await openDatabase(
        dbPath,
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS $_tablePoints (
              event_id TEXT PRIMARY KEY,
              inspection_id TEXT NOT NULL,
              employee_id TEXT NOT NULL,
              latitude REAL NOT NULL,
              longitude REAL NOT NULL,
              accuracy REAL,
              speed REAL,
              heading REAL,
              captured_at TEXT NOT NULL,
              status TEXT NOT NULL,
              source TEXT NOT NULL,
              synced INTEGER NOT NULL DEFAULT 0
            )
          ''');
          await db.execute('''
            CREATE TABLE IF NOT EXISTS $_tableSession (
              inspection_id TEXT PRIMARY KEY,
              employee_id TEXT NOT NULL,
              file_no TEXT NOT NULL,
              status TEXT NOT NULL,
              started_at_ms INTEGER NOT NULL,
              auto_stop_at_ms INTEGER NOT NULL,
              stopped_at_iso TEXT,
              stop_reason TEXT
            )
          ''');
        },
      );
      return _db;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSession(TrackingSessionSnapshot session) async {
    final db = await _database();
    if (db == null) return;
    await db.insert(
      _tableSession,
      {
        'inspection_id': session.inspectionId,
        'employee_id': session.employeeId,
        'file_no': session.fileNo,
        'status': session.status,
        'started_at_ms': session.startedAtMs,
        'auto_stop_at_ms': session.autoStopAtMs,
        'stopped_at_iso': session.stoppedAtIso,
        'stop_reason': session.stopReason,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<TrackingSessionSnapshot?> getActiveSession() async {
    final db = await _database();
    if (db == null) return null;
    final rows = await db.query(
      _tableSession,
      where: 'status = ?',
      whereArgs: ['ACTIVE'],
      orderBy: 'started_at_ms DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final r = rows.first;
    return TrackingSessionSnapshot(
      inspectionId: (r['inspection_id'] ?? '').toString(),
      employeeId: (r['employee_id'] ?? '').toString(),
      fileNo: (r['file_no'] ?? '').toString(),
      status: (r['status'] ?? 'ACTIVE').toString(),
      startedAtMs: (r['started_at_ms'] as num?)?.toInt() ?? 0,
      autoStopAtMs: (r['auto_stop_at_ms'] as num?)?.toInt() ?? 0,
      stoppedAtIso: r['stopped_at_iso']?.toString(),
      stopReason: r['stop_reason']?.toString(),
    );
  }

  Future<void> queueOfflinePoint(TrackingPoint point) async {
    final db = await _database();
    if (db == null) return;
    await db.insert(
      _tablePoints,
      point.toDbRow(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<int> getPendingCount({String? inspectionId}) async {
    final db = await _database();
    if (db == null) return 0;
    final rows = inspectionId != null
        ? await db.rawQuery(
            'SELECT COUNT(*) AS cnt FROM $_tablePoints WHERE synced = 0 AND inspection_id = ?',
            [inspectionId],
          )
        : await db.rawQuery(
            'SELECT COUNT(*) AS cnt FROM $_tablePoints WHERE synced = 0',
          );
    if (rows.isEmpty) return 0;
    return (rows.first['cnt'] as num?)?.toInt() ?? 0;
  }

  Future<bool> sendStart(TrackingPoint point) async {
    try {
      await _client.postRoot('/api/tracking/start', body: point.toApiPayload());
      return true;
    } catch (_) {
      await queueOfflinePoint(point);
      return false;
    }
  }

  Future<TrackingArrivalOutcome> sendArrived(
    TrackingPoint point, {
    double? propertyLat,
    double? propertyLng,
    double geofenceMeters = TrackingFeatureConfig.defaultGeofenceMeters,
  }) async {
    try {
      final res = await _client.postRoot(
        '/api/tracking/arrived',
        body: {
          ...point.toApiPayload(),
          'geofenceMeters': geofenceMeters,
        },
      );
      if (res is Map<String, dynamic>) {
        return TrackingArrivalOutcome(
          distanceMeters: (res['distanceMeters'] as num?)?.toDouble(),
          geofenceMeters:
              (res['geofenceMeters'] as num?)?.toDouble() ?? geofenceMeters,
          outsideGeofence: res['outsideGeofence'] == true,
          warning: res['warning']?.toString(),
        );
      }
    } catch (_) {
      await queueOfflinePoint(point);
    }

    final localDist = TrackingPosition.distanceMetersBetween(
      point.latitude,
      point.longitude,
      propertyLat,
      propertyLng,
    );
    final outside = localDist != null && localDist > geofenceMeters;
    return TrackingArrivalOutcome(
      distanceMeters: localDist,
      geofenceMeters: geofenceMeters,
      outsideGeofence: outside,
      warning: outside
          ? 'You are ${localDist.round()}m away from the assigned property (limit: ${geofenceMeters.round()}m).'
          : null,
    );
  }

  Future<bool> sendInspection(TrackingPoint point) async {
    try {
      await _client.postRoot(
        '/api/tracking/inspection',
        body: point.toApiPayload(),
      );
      return true;
    } catch (_) {
      await queueOfflinePoint(point);
      return false;
    }
  }

  Future<bool> sendStop({
    required String inspectionId,
    TrackingPosition? position,
    required String reason,
    required String stoppedAtUtc,
    required String eventId,
  }) async {
    try {
      await _client.postRoot(
        '/api/tracking/stop',
        body: {
          'inspectionId': inspectionId,
          if (position != null) ...{
            'latitude': position.latitude,
            'longitude': position.longitude,
            if (position.accuracy != null) 'accuracy': position.accuracy,
          },
          'stoppedAt': stoppedAtUtc,
          'capturedAt': stoppedAtUtc,
          'eventId': eventId,
          'reason': reason,
          'source': 'flutter_gps',
        },
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<int> syncPendingOfflinePoints() async {
    final db = await _database();
    if (db == null) return 0;

    int uploaded = 0;
    while (true) {
      final rows = await db.query(
        _tablePoints,
        where: 'synced = 0',
        orderBy: 'captured_at ASC',
        limit: 50,
      );
      if (rows.isEmpty) break;

      final points = rows.map(TrackingPoint.fromDbRow).toList();
      final byInspection = <String, List<TrackingPoint>>{};
      for (final pt in points) {
        byInspection.putIfAbsent(pt.inspectionId, () => []).add(pt);
      }

      var anyOk = false;
      for (final entry in byInspection.entries) {
        try {
          await _client.postRoot(
            '/api/tracking/location',
            body: {
              'inspectionId': entry.key,
              'points': entry.value.map((e) => e.toApiPayload()).toList(),
            },
          );
          final ids = entry.value.map((e) => e.eventId).toList();
          final placeholders = List.filled(ids.length, '?').join(',');
          await db.delete(
            _tablePoints,
            where: 'event_id IN ($placeholders)',
            whereArgs: ids,
          );
          uploaded += entry.value.length;
          anyOk = true;
        } on ApiException catch (e) {
          if (e.statusCode == 400 || e.statusCode == 403 || e.statusCode == 404) {
            final ids = entry.value.map((e) => e.eventId).toList();
            final placeholders = List.filled(ids.length, '?').join(',');
            await db.delete(
              _tablePoints,
              where: 'event_id IN ($placeholders)',
              whereArgs: ids,
            );
            anyOk = true;
          }
        } catch (_) {
          return uploaded;
        }
      }
      if (!anyOk) break;
    }
    return uploaded;
  }
}
