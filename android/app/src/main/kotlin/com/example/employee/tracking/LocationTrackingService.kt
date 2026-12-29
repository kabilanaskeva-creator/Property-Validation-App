package com.example.employee.tracking

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.net.ConnectivityManager
import android.net.Network
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import com.example.employee.MainActivity
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import java.util.UUID
import java.util.concurrent.Executors

class LocationTrackingService : Service() {

    companion object {
        const val ACTION_START = "com.example.employee.tracking.ACTION_START"
        const val ACTION_STOP = "com.example.employee.tracking.ACTION_STOP"
        const val ACTION_FLUSH = "com.example.employee.tracking.ACTION_FLUSH"

        const val EXTRA_INSPECTION_ID = "inspectionId"
        const val EXTRA_EMPLOYEE_ID = "employeeId"
        const val EXTRA_FILE_NO = "fileNo"
        const val EXTRA_BASE_URL = "baseUrl"
        const val EXTRA_MAX_HOURS = "maxHours"
        const val EXTRA_REASON = "reason"
        const val EXTRA_LAT = "latitude"
        const val EXTRA_LNG = "longitude"
        const val EXTRA_ACCURACY = "accuracy"
        const val EXTRA_EVENT_ID = "eventId"

        const val CHANNEL_ID = "live_inspection_tracking"
        const val NOTIFICATION_ID = 7401
        private const val SAMPLE_INTERVAL_MS = 30_000L
        private const val MIN_DISTANCE_METERS = 0f

        @Volatile
        var isRunning: Boolean = false
            private set

        @Volatile
        var activeInspectionId: String? = null
            private set

        fun nowUtcIso(): String {
            val fmt = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.US)
            fmt.timeZone = TimeZone.getTimeZone("UTC")
            return fmt.format(Date())
        }
    }

    private lateinit var db: TrackingDatabaseHelper
    private lateinit var uploader: TrackingApiUploader
    private val mainHandler = Handler(Looper.getMainLooper())
    private val ioExecutor = Executors.newSingleThreadExecutor()

    private var locationManager: LocationManager? = null
    private var gpsListener: LocationListener? = null
    private var netListener: LocationListener? = null
    private var connectivityManager: ConnectivityManager? = null
    private var networkCallback: ConnectivityManager.NetworkCallback? = null

    private var lastSavedAtMs: Long = 0L

    private val periodicFlushRunnable = object : Runnable {
        override fun run() {
            val session = db.getSession()
            if (session == null || !session.isActive) {
                return
            }
            if (System.currentTimeMillis() >= session.autoStopAtMs) {
                handleAutoTimeout(session)
                return
            }
            triggerUploadFlush()
            mainHandler.postDelayed(this, SAMPLE_INTERVAL_MS)
        }
    }

    override fun onCreate() {
        super.onCreate()
        db = TrackingDatabaseHelper.getInstance(applicationContext)
        uploader = TrackingApiUploader(db)
        locationManager = getSystemService(Context.LOCATION_SERVICE) as? LocationManager
        connectivityManager = getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
        ensureNotificationChannel()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                val reason = intent.getStringExtra(EXTRA_REASON) ?: "submitted"
                val lat = if (intent.hasExtra(EXTRA_LAT)) intent.getDoubleExtra(EXTRA_LAT, 0.0) else null
                val lng = if (intent.hasExtra(EXTRA_LNG)) intent.getDoubleExtra(EXTRA_LNG, 0.0) else null
                val acc = if (intent.hasExtra(EXTRA_ACCURACY)) intent.getDoubleExtra(EXTRA_ACCURACY, 0.0) else null
                val evtId = intent.getStringExtra(EXTRA_EVENT_ID)
                stopActiveTracking(reason, lat, lng, acc, evtId)
                return START_NOT_STICKY
            }

            ACTION_FLUSH -> {
                triggerUploadFlush()
                return START_NOT_STICKY
            }

            else -> {
                val session = db.getSession()
                val inspectionId = intent?.getStringExtra(EXTRA_INSPECTION_ID) ?: session?.inspectionId
                val employeeId = intent?.getStringExtra(EXTRA_EMPLOYEE_ID) ?: session?.employeeId
                val fileNo = intent?.getStringExtra(EXTRA_FILE_NO) ?: session?.fileNo ?: ""
                val baseUrl = intent?.getStringExtra(EXTRA_BASE_URL) ?: session?.baseUrl ?: db.getBaseUrl()
                val maxHours = intent?.getDoubleExtra(EXTRA_MAX_HOURS, 12.0) ?: 12.0

                if (inspectionId.isNullOrBlank() || employeeId.isNullOrBlank()) {
                    stopSelf()
                    return START_NOT_STICKY
                }

                val now = System.currentTimeMillis()
                val startedAtMs = if (session != null && session.inspectionId == inspectionId && session.isActive) {
                    session.startedAtMs
                } else {
                    now
                }
                val autoStopAtMs = if (session != null && session.inspectionId == inspectionId && session.isActive) {
                    session.autoStopAtMs
                } else {
                    startedAtMs + (maxHours * 3600_000.0).toLong()
                }

                if (now >= autoStopAtMs) {
                    handleAutoTimeout(
                        NativeTrackingSession(
                            inspectionId = inspectionId,
                            employeeId = employeeId,
                            fileNo = fileNo,
                            baseUrl = baseUrl,
                            startedAtMs = startedAtMs,
                            autoStopAtMs = autoStopAtMs,
                            stoppedAtIso = nowUtcIso(),
                            stopReason = "auto_timeout",
                            stopLatitude = null,
                            stopLongitude = null,
                            stopAccuracy = null,
                            stopEventId = null,
                            isActive = false,
                            stopPendingSync = true
                        )
                    )
                    return START_NOT_STICKY
                }

                // Prevent duplicate listeners if already active for the same inspection
                db.upsertSession(
                    NativeTrackingSession(
                        inspectionId = inspectionId,
                        employeeId = employeeId,
                        fileNo = fileNo,
                        baseUrl = baseUrl,
                        startedAtMs = startedAtMs,
                        autoStopAtMs = autoStopAtMs,
                        stoppedAtIso = null,
                        stopReason = null,
                        stopLatitude = null,
                        stopLongitude = null,
                        stopAccuracy = null,
                        stopEventId = null,
                        isActive = true,
                        stopPendingSync = false
                    )
                )

                val notification = buildNotification(
                    title = "Live Site Visit Tracking Active",
                    body = if (fileNo.isNotBlank()) "Tracking location for $fileNo" else "Recording GPS updates every 30s"
                )
                startForegroundCompat(notification)
                isRunning = true
                activeInspectionId = inspectionId
                startLocationUpdates()
                registerNetworkCallback()

                mainHandler.removeCallbacks(periodicFlushRunnable)
                mainHandler.postDelayed(periodicFlushRunnable, SAMPLE_INTERVAL_MS)
                triggerUploadFlush()
                return START_STICKY
            }
        }
    }

    private fun startForegroundCompat(notification: Notification) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun startLocationUpdates() {
        stopLocationUpdates()
        val hasFine = ContextCompat.checkSelfPermission(this, Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED
        val hasCoarse = ContextCompat.checkSelfPermission(this, Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED
        if (!hasFine && !hasCoarse) {
            stopActiveTracking("permission_revoked", null, null, null, null)
            return
        }

        val lm = locationManager ?: return
        val listener = object : LocationListener {
            override fun onLocationChanged(location: Location) {
                onNewLocation(location)
            }

            @Deprecated("Deprecated in Android API 29")
            override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}
            override fun onProviderEnabled(provider: String) {}
            override fun onProviderDisabled(provider: String) {}
        }

        try {
            if (hasFine && lm.isProviderEnabled(LocationManager.GPS_PROVIDER)) {
                gpsListener = listener
                lm.requestLocationUpdates(
                    LocationManager.GPS_PROVIDER,
                    SAMPLE_INTERVAL_MS,
                    MIN_DISTANCE_METERS,
                    listener,
                    Looper.getMainLooper()
                )
            }
        } catch (_: Exception) {
        }

        try {
            val netListenerObj = object : LocationListener {
                override fun onLocationChanged(location: Location) {
                    onNewLocation(location)
                }

                @Deprecated("Deprecated in Android API 29")
                override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}
                override fun onProviderEnabled(provider: String) {}
                override fun onProviderDisabled(provider: String) {}
            }
            if (lm.isProviderEnabled(LocationManager.NETWORK_PROVIDER)) {
                netListener = netListenerObj
                lm.requestLocationUpdates(
                    LocationManager.NETWORK_PROVIDER,
                    SAMPLE_INTERVAL_MS,
                    MIN_DISTANCE_METERS,
                    netListenerObj,
                    Looper.getMainLooper()
                )
            }
        } catch (_: Exception) {
        }
    }

    private fun stopLocationUpdates() {
        val lm = locationManager ?: return
        gpsListener?.let {
            try {
                lm.removeUpdates(it)
            } catch (_: Exception) {
            }
        }
        netListener?.let {
            try {
                lm.removeUpdates(it)
            } catch (_: Exception) {
            }
        }
        gpsListener = null
        netListener = null
    }

    private fun onNewLocation(location: Location) {
        val session = db.getSession() ?: return
        if (!session.isActive) return
        val now = System.currentTimeMillis()
        if (now >= session.autoStopAtMs) {
            handleAutoTimeout(session)
            return
        }
        // Throttle fused GPS+Network callbacks so we target ~30s spacing
        if (now - lastSavedAtMs < 20_000L) return
        lastSavedAtMs = now

        val pt = NativeTrackingPoint(
            eventId = "fg_${UUID.randomUUID()}",
            inspectionId = session.inspectionId,
            employeeId = session.employeeId,
            latitude = location.latitude,
            longitude = location.longitude,
            accuracy = if (location.hasAccuracy()) location.accuracy.toDouble() else null,
            speed = if (location.hasSpeed()) location.speed.toDouble() else null,
            heading = if (location.hasBearing()) location.bearing.toDouble() else null,
            capturedAt = nowUtcIso(),
            status = "ACTIVE",
            source = "android_fg_service"
        )
        db.insertPoint(pt)
    }

    private fun triggerUploadFlush() {
        ioExecutor.execute {
            val res = uploader.flushAllPending()
            if (res.remoteStopped) {
                mainHandler.post {
                    stopActiveTracking("remote_stopped", null, null, null, null)
                }
            }
        }
    }

    private fun handleAutoTimeout(session: NativeTrackingSession) {
        stopActiveTracking("auto_timeout", null, null, null, "auto_${UUID.randomUUID()}")
    }

    private fun stopActiveTracking(
        reason: String,
        lat: Double?,
        lng: Double?,
        accuracy: Double?,
        eventId: String?
    ) {
        stopLocationUpdates()
        mainHandler.removeCallbacks(periodicFlushRunnable)
        unregisterNetworkCallback()

        val existing = db.getSession()
        if (existing != null) {
            db.upsertSession(
                existing.copy(
                    isActive = false,
                    stoppedAtIso = existing.stoppedAtIso ?: nowUtcIso(),
                    stopReason = reason,
                    stopLatitude = lat ?: existing.stopLatitude,
                    stopLongitude = lng ?: existing.stopLongitude,
                    stopAccuracy = accuracy ?: existing.stopAccuracy,
                    stopEventId = eventId ?: existing.stopEventId ?: "stop_${UUID.randomUUID()}",
                    stopPendingSync = true
                )
            )
        }

        isRunning = false
        activeInspectionId = null

        ioExecutor.execute {
            uploader.flushAllPending()
            mainHandler.post {
                stopForeground(STOP_FOREGROUND_REMOVE)
                stopSelf()
            }
        }
    }

    private fun registerNetworkCallback() {
        if (networkCallback != null) return
        val cm = connectivityManager ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            val cb = object : ConnectivityManager.NetworkCallback() {
                override fun onAvailable(network: Network) {
                    triggerUploadFlush()
                }
            }
            try {
                cm.registerDefaultNetworkCallback(cb)
                networkCallback = cb
            } catch (_: Exception) {
            }
        }
    }

    private fun unregisterNetworkCallback() {
        val cm = connectivityManager ?: return
        val cb = networkCallback ?: return
        try {
            cm.unregisterNetworkCallback(cb)
        } catch (_: Exception) {
        }
        networkCallback = null
    }

    private fun ensureNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(NotificationManager::class.java)
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Live Site Visit Tracking",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Displays active GPS location tracking during site visits"
                setShowBadge(false)
            }
            manager?.createNotificationChannel(channel)
        }
    }

    private fun buildNotification(title: String, body: String): Notification {
        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pending = PendingIntent.getActivity(
            this,
            0,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle(title)
            .setContentText(body)
            .setSmallIcon(applicationInfo.icon)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setContentIntent(pending)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .build()
    }

    override fun onDestroy() {
        stopLocationUpdates()
        unregisterNetworkCallback()
        mainHandler.removeCallbacks(periodicFlushRunnable)
        ioExecutor.shutdown()
        isRunning = false
        activeInspectionId = null
        super.onDestroy()
    }
}
