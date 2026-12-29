package com.example.employee.tracking

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteOpenHelper

data class NativeTrackingPoint(
    val eventId: String,
    val inspectionId: String,
    val employeeId: String,
    val latitude: Double,
    val longitude: Double,
    val accuracy: Double?,
    val speed: Double?,
    val heading: Double?,
    val capturedAt: String,
    val status: String,
    val source: String
)

data class NativeTrackingSession(
    val inspectionId: String,
    val employeeId: String,
    val fileNo: String,
    val baseUrl: String,
    val startedAtMs: Long,
    val autoStopAtMs: Long,
    val stoppedAtIso: String?,
    val stopReason: String?,
    val stopLatitude: Double?,
    val stopLongitude: Double?,
    val stopAccuracy: Double?,
    val stopEventId: String?,
    val isActive: Boolean,
    val stopPendingSync: Boolean
)

class TrackingDatabaseHelper(private val appContext: Context) :
    SQLiteOpenHelper(appContext, DB_NAME, null, DB_VERSION) {

    companion object {
        private const val DB_NAME = "inspection_tracking_native.db"
        private const val DB_VERSION = 1
        private const val TABLE_POINTS = "native_tracking_points"
        private const val TABLE_SESSION = "native_tracking_session"
        private const val FLUTTER_PREFS = "FlutterSharedPreferences"
        private const val NATIVE_AUTH_PREFS = "ya_native_tracking_auth"

        @Volatile
        private var instance: TrackingDatabaseHelper? = null

        fun getInstance(context: Context): TrackingDatabaseHelper {
            return instance ?: synchronized(this) {
                instance ?: TrackingDatabaseHelper(context.applicationContext).also {
                    instance = it
                }
            }
        }
    }

    override fun onCreate(db: SQLiteDatabase) {
        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS $TABLE_POINTS (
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
            """.trimIndent()
        )
        db.execSQL(
            "CREATE INDEX IF NOT EXISTS idx_points_insp_synced ON $TABLE_POINTS(inspection_id, synced, captured_at)"
        )
        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS $TABLE_SESSION (
                id INTEGER PRIMARY KEY CHECK (id = 1),
                inspection_id TEXT NOT NULL,
                employee_id TEXT NOT NULL,
                file_no TEXT NOT NULL DEFAULT '',
                base_url TEXT NOT NULL,
                started_at_ms INTEGER NOT NULL,
                auto_stop_at_ms INTEGER NOT NULL,
                stopped_at_iso TEXT,
                stop_reason TEXT,
                stop_latitude REAL,
                stop_longitude REAL,
                stop_accuracy REAL,
                stop_event_id TEXT,
                is_active INTEGER NOT NULL DEFAULT 1,
                stop_pending_sync INTEGER NOT NULL DEFAULT 0
            )
            """.trimIndent()
        )
    }

    override fun onUpgrade(db: SQLiteDatabase, oldVersion: Int, newVersion: Int) {
        onCreate(db)
    }

    @Synchronized
    fun saveCredentials(baseUrl: String?, accessToken: String?, refreshCookie: String?) {
        val nativePrefs = appContext.getSharedPreferences(NATIVE_AUTH_PREFS, Context.MODE_PRIVATE)
        nativePrefs.edit().apply {
            if (!baseUrl.isNullOrBlank()) putString("base_url", baseUrl.trim().trimEnd('/'))
            if (accessToken != null) putString("access_token", accessToken)
            if (refreshCookie != null) putString("refresh_cookie", refreshCookie)
            apply()
        }

        // Mirror refreshed tokens back into FlutterSharedPreferences so Dart & Kotlin share one refresh family
        val flutterPrefs = appContext.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
        flutterPrefs.edit().apply {
            if (accessToken != null) putString("flutter.ya_access_token", accessToken)
            if (refreshCookie != null) putString("flutter.ya_refresh_cookie", refreshCookie)
            apply()
        }
    }

    @Synchronized
    fun clearCredentials() {
        appContext.getSharedPreferences(NATIVE_AUTH_PREFS, Context.MODE_PRIVATE).edit().clear().apply()
    }

    @Synchronized
    fun getBaseUrl(): String {
        val nativeUrl = appContext.getSharedPreferences(NATIVE_AUTH_PREFS, Context.MODE_PRIVATE)
            .getString("base_url", null)
        if (!nativeUrl.isNullOrBlank()) return nativeUrl
        val flutterUrl = appContext.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
            .getString("flutter.ya_server_base_url", null)
        if (!flutterUrl.isNullOrBlank()) return flutterUrl.trim().trimEnd('/')
        return getSession()?.baseUrl ?: "https://yassociates.askeva.io/api/v1"
    }

    @Synchronized
    fun getAccessToken(): String? {
        val flutterToken = appContext.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
            .getString("flutter.ya_access_token", null)
        if (!flutterToken.isNullOrBlank()) return flutterToken
        return appContext.getSharedPreferences(NATIVE_AUTH_PREFS, Context.MODE_PRIVATE)
            .getString("access_token", null)
    }

    @Synchronized
    fun getRefreshCookie(): String? {
        val flutterCookie = appContext.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
            .getString("flutter.ya_refresh_cookie", null)
        if (!flutterCookie.isNullOrBlank()) return flutterCookie
        return appContext.getSharedPreferences(NATIVE_AUTH_PREFS, Context.MODE_PRIVATE)
            .getString("refresh_cookie", null)
    }

    @Synchronized
    fun upsertSession(session: NativeTrackingSession) {
        val cv = ContentValues().apply {
            put("id", 1)
            put("inspection_id", session.inspectionId)
            put("employee_id", session.employeeId)
            put("file_no", session.fileNo)
            put("base_url", session.baseUrl)
            put("started_at_ms", session.startedAtMs)
            put("auto_stop_at_ms", session.autoStopAtMs)
            put("stopped_at_iso", session.stoppedAtIso)
            put("stop_reason", session.stopReason)
            if (session.stopLatitude != null) put("stop_latitude", session.stopLatitude) else putNull("stop_latitude")
            if (session.stopLongitude != null) put("stop_longitude", session.stopLongitude) else putNull("stop_longitude")
            if (session.stopAccuracy != null) put("stop_accuracy", session.stopAccuracy) else putNull("stop_accuracy")
            put("stop_event_id", session.stopEventId)
            put("is_active", if (session.isActive) 1 else 0)
            put("stop_pending_sync", if (session.stopPendingSync) 1 else 0)
        }
        writableDatabase.insertWithOnConflict(TABLE_SESSION, null, cv, SQLiteDatabase.CONFLICT_REPLACE)
    }

    @Synchronized
    fun getSession(): NativeTrackingSession? {
        readableDatabase.rawQuery("SELECT * FROM $TABLE_SESSION WHERE id = 1", null).use { c ->
            if (!c.moveToFirst()) return null
            return NativeTrackingSession(
                inspectionId = c.getString(c.getColumnIndexOrThrow("inspection_id")),
                employeeId = c.getString(c.getColumnIndexOrThrow("employee_id")),
                fileNo = c.getString(c.getColumnIndexOrThrow("file_no")) ?: "",
                baseUrl = c.getString(c.getColumnIndexOrThrow("base_url")),
                startedAtMs = c.getLong(c.getColumnIndexOrThrow("started_at_ms")),
                autoStopAtMs = c.getLong(c.getColumnIndexOrThrow("auto_stop_at_ms")),
                stoppedAtIso = c.getString(c.getColumnIndexOrThrow("stopped_at_iso")),
                stopReason = c.getString(c.getColumnIndexOrThrow("stop_reason")),
                stopLatitude = c.getIndexOrNull("stop_latitude")?.let { if (c.isNull(it)) null else c.getDouble(it) },
                stopLongitude = c.getIndexOrNull("stop_longitude")?.let { if (c.isNull(it)) null else c.getDouble(it) },
                stopAccuracy = c.getIndexOrNull("stop_accuracy")?.let { if (c.isNull(it)) null else c.getDouble(it) },
                stopEventId = c.getString(c.getColumnIndexOrThrow("stop_event_id")),
                isActive = c.getInt(c.getColumnIndexOrThrow("is_active")) == 1,
                stopPendingSync = c.getInt(c.getColumnIndexOrThrow("stop_pending_sync")) == 1
            )
        }
    }

    private fun android.database.Cursor.getIndexOrNull(name: String): Int? {
        val idx = getColumnIndex(name)
        return if (idx >= 0) idx else null
    }

    @Synchronized
    fun insertPoint(point: NativeTrackingPoint) {
        val cv = ContentValues().apply {
            put("event_id", point.eventId)
            put("inspection_id", point.inspectionId)
            put("employee_id", point.employeeId)
            put("latitude", point.latitude)
            put("longitude", point.longitude)
            if (point.accuracy != null) put("accuracy", point.accuracy) else putNull("accuracy")
            if (point.speed != null) put("speed", point.speed) else putNull("speed")
            if (point.heading != null) put("heading", point.heading) else putNull("heading")
            put("captured_at", point.capturedAt)
            put("status", point.status)
            put("source", point.source)
            put("synced", 0)
        }
        writableDatabase.insertWithOnConflict(TABLE_POINTS, null, cv, SQLiteDatabase.CONFLICT_IGNORE)
    }

    @Synchronized
    fun getUnsyncedPoints(inspectionId: String? = null, limit: Int = 50): List<NativeTrackingPoint> {
        val list = mutableListOf<NativeTrackingPoint>()
        val sql = if (inspectionId != null) {
            "SELECT * FROM $TABLE_POINTS WHERE synced = 0 AND inspection_id = ? ORDER BY captured_at ASC LIMIT ?"
        } else {
            "SELECT * FROM $TABLE_POINTS WHERE synced = 0 ORDER BY captured_at ASC LIMIT ?"
        }
        val args = if (inspectionId != null) arrayOf(inspectionId, limit.toString()) else arrayOf(limit.toString())
        readableDatabase.rawQuery(sql, args).use { c ->
            while (c.moveToNext()) {
                val accIdx = c.getColumnIndexOrThrow("accuracy")
                val spdIdx = c.getColumnIndexOrThrow("speed")
                val hdgIdx = c.getColumnIndexOrThrow("heading")
                list.add(
                    NativeTrackingPoint(
                        eventId = c.getString(c.getColumnIndexOrThrow("event_id")),
                        inspectionId = c.getString(c.getColumnIndexOrThrow("inspection_id")),
                        employeeId = c.getString(c.getColumnIndexOrThrow("employee_id")),
                        latitude = c.getDouble(c.getColumnIndexOrThrow("latitude")),
                        longitude = c.getDouble(c.getColumnIndexOrThrow("longitude")),
                        accuracy = if (c.isNull(accIdx)) null else c.getDouble(accIdx),
                        speed = if (c.isNull(spdIdx)) null else c.getDouble(spdIdx),
                        heading = if (c.isNull(hdgIdx)) null else c.getDouble(hdgIdx),
                        capturedAt = c.getString(c.getColumnIndexOrThrow("captured_at")),
                        status = c.getString(c.getColumnIndexOrThrow("status")),
                        source = c.getString(c.getColumnIndexOrThrow("source"))
                    )
                )
            }
        }
        return list
    }

    @Synchronized
    fun markSyncedAndPrune(eventIds: List<String>) {
        if (eventIds.isEmpty()) return
        val db = writableDatabase
        db.beginTransaction()
        try {
            for (chunk in eventIds.chunked(200)) {
                val placeholders = chunk.joinToString(",") { "?" }
                db.delete(TABLE_POINTS, "event_id IN ($placeholders)", chunk.toTypedArray())
            }
            db.setTransactionSuccessful()
        } finally {
            db.endTransaction()
        }
    }

    @Synchronized
    fun countPendingPoints(inspectionId: String? = null): Int {
        val sql = if (inspectionId != null) {
            "SELECT COUNT(*) FROM $TABLE_POINTS WHERE synced = 0 AND inspection_id = ?"
        } else {
            "SELECT COUNT(*) FROM $TABLE_POINTS WHERE synced = 0"
        }
        val args = if (inspectionId != null) arrayOf(inspectionId) else null
        readableDatabase.rawQuery(sql, args).use { c ->
            return if (c.moveToFirst()) c.getInt(0) else 0
        }
    }
}
