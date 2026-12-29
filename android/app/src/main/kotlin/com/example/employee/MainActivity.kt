package com.example.employee

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.OpenableColumns
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.example.employee.tracking.LocationTrackingService
import com.example.employee.tracking.NativeTrackingPoint
import com.example.employee.tracking.TrackingApiUploader
import com.example.employee.tracking.TrackingDatabaseHelper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    companion object {
        private const val MEDIA_CHANNEL = "com.example.employee/media_picker"
        private const val VOICE_CHANNEL = "com.example.employee/voice_recorder"
        private const val TRACKING_CHANNEL = "com.example.employee/live_tracking"
        private const val PICK_FILE_REQUEST_CODE = 4091
        private const val AUDIO_PERMISSION_REQUEST_CODE = 4092
    }

    private var pendingResult: MethodChannel.Result? = null
    private var pendingAudioPermissionResult: MethodChannel.Result? = null
    private var pendingAudioFileNamePrefix: String = "voice_note"
    private lateinit var voiceRecorder: VoiceRecorderManager
    private val trackingExecutor = Executors.newSingleThreadExecutor()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        voiceRecorder = VoiceRecorderManager(applicationContext)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            MEDIA_CHANNEL
        ).setMethodCallHandler { call, result ->
            if (call.method == "pickFile") {
                pendingResult?.error("CANCELLED", "Another file selection started", null)
                pendingResult = result

                val mimeType = call.argument<String>("mimeType") ?: "*/*"
                val extraMimeTypes = call.argument<List<String>>("extraMimeTypes")

                val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = mimeType
                    if (!extraMimeTypes.isNullOrEmpty()) {
                        putExtra(Intent.EXTRA_MIME_TYPES, extraMimeTypes.toTypedArray())
                    }
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                }

                try {
                    startActivityForResult(intent, PICK_FILE_REQUEST_CODE)
                } catch (e: Exception) {
                    val fallback = Intent(Intent.ACTION_GET_CONTENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = mimeType
                    }
                    try {
                        startActivityForResult(fallback, PICK_FILE_REQUEST_CODE)
                    } catch (err: Exception) {
                        pendingResult?.error("PICK_FAILED", err.message, null)
                        pendingResult = null
                    }
                }
            } else {
                result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            VOICE_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "startRecording" -> {
                    val prefix = call.argument<String>("fileNamePrefix") ?: "voice_note"
                    val hasPermission = ContextCompat.checkSelfPermission(
                        this,
                        Manifest.permission.RECORD_AUDIO
                    ) == PackageManager.PERMISSION_GRANTED

                    if (!hasPermission) {
                        pendingAudioPermissionResult?.error("CANCELLED", "Superseded permission request", null)
                        pendingAudioPermissionResult = result
                        pendingAudioFileNamePrefix = prefix
                        ActivityCompat.requestPermissions(
                            this,
                            arrayOf(Manifest.permission.RECORD_AUDIO),
                            AUDIO_PERMISSION_REQUEST_CODE
                        )
                    } else {
                        try {
                            result.success(voiceRecorder.startRecording(prefix))
                        } catch (e: Exception) {
                            result.error("RECORD_ERROR", e.message, null)
                        }
                    }
                }
                "stopRecording" -> {
                    try {
                        result.success(voiceRecorder.stopRecording())
                    } catch (e: Exception) {
                        result.error("STOP_ERROR", e.message, null)
                    }
                }
                "cancelRecording" -> {
                    voiceRecorder.cancelRecording()
                    result.success(true)
                }
                "getAmplitude" -> {
                    result.success(voiceRecorder.getAmplitude())
                }
                "playAudio" -> {
                    val path = call.argument<String>("path")
                    if (path.isNullOrBlank()) {
                        result.error("INVALID_PATH", "Audio path is required", null)
                    } else {
                        try {
                            result.success(voiceRecorder.playAudio(path))
                        } catch (e: Exception) {
                            result.error("PLAY_ERROR", e.message, null)
                        }
                    }
                }
                "pauseAudio" -> {
                    voiceRecorder.pauseAudio()
                    result.success(true)
                }
                "resumeAudio" -> {
                    voiceRecorder.resumeAudio()
                    result.success(true)
                }
                "seekAudio" -> {
                    val positionMs = call.argument<Int>("positionMs") ?: 0
                    voiceRecorder.seekAudio(positionMs)
                    result.success(true)
                }
                "stopAudio" -> {
                    voiceRecorder.stopAudio()
                    result.success(true)
                }
                "getPlaybackState" -> {
                    result.success(voiceRecorder.getPlaybackState())
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            TRACKING_CHANNEL
        ).setMethodCallHandler { call, result ->
            val trackingDb = TrackingDatabaseHelper.getInstance(applicationContext)
            when (call.method) {
                "syncAuthTokens" -> {
                    val baseUrl = call.argument<String>("baseUrl")
                    val accessToken = call.argument<String>("accessToken")
                    val refreshCookie = call.argument<String>("refreshCookie")
                    val clear = call.argument<Boolean>("clear") == true
                    if (clear) {
                        trackingDb.clearCredentials()
                    } else {
                        trackingDb.saveCredentials(baseUrl, accessToken, refreshCookie)
                    }
                    result.success(true)
                }

                "startTrackingService" -> {
                    val inspectionId = call.argument<String>("inspectionId") ?: ""
                    val employeeId = call.argument<String>("employeeId") ?: ""
                    if (inspectionId.isBlank() || employeeId.isBlank()) {
                        result.error("INVALID_ARGS", "inspectionId and employeeId are required", null)
                        return@setMethodCallHandler
                    }
                    val fileNo = call.argument<String>("fileNo") ?: ""
                    val baseUrl = call.argument<String>("baseUrl") ?: trackingDb.getBaseUrl()
                    val accessToken = call.argument<String>("accessToken")
                    val refreshCookie = call.argument<String>("refreshCookie")
                    val maxHours = call.argument<Double>("maxHours") ?: 12.0

                    trackingDb.saveCredentials(baseUrl, accessToken, refreshCookie)

                    val serviceIntent = Intent(this, LocationTrackingService::class.java).apply {
                        action = LocationTrackingService.ACTION_START
                        putExtra(LocationTrackingService.EXTRA_INSPECTION_ID, inspectionId)
                        putExtra(LocationTrackingService.EXTRA_EMPLOYEE_ID, employeeId)
                        putExtra(LocationTrackingService.EXTRA_FILE_NO, fileNo)
                        putExtra(LocationTrackingService.EXTRA_BASE_URL, baseUrl)
                        putExtra(LocationTrackingService.EXTRA_MAX_HOURS, maxHours)
                    }
                    ContextCompat.startForegroundService(this, serviceIntent)
                    result.success(true)
                }

                "stopTrackingService" -> {
                    val reason = call.argument<String>("reason") ?: "submitted"
                    val lat = call.argument<Double>("latitude")
                    val lng = call.argument<Double>("longitude")
                    val acc = call.argument<Double>("accuracy")
                    val evtId = call.argument<String>("eventId")

                    val stopIntent = Intent(this, LocationTrackingService::class.java).apply {
                        action = LocationTrackingService.ACTION_STOP
                        putExtra(LocationTrackingService.EXTRA_REASON, reason)
                        if (lat != null) putExtra(LocationTrackingService.EXTRA_LAT, lat)
                        if (lng != null) putExtra(LocationTrackingService.EXTRA_LNG, lng)
                        if (acc != null) putExtra(LocationTrackingService.EXTRA_ACCURACY, acc)
                        if (evtId != null) putExtra(LocationTrackingService.EXTRA_EVENT_ID, evtId)
                    }
                    startService(stopIntent)
                    result.success(true)
                }

                "queueNativePoint" -> {
                    val eventId = call.argument<String>("eventId") ?: ""
                    val inspectionId = call.argument<String>("inspectionId") ?: ""
                    val employeeId = call.argument<String>("employeeId") ?: ""
                    val lat = call.argument<Double>("latitude")
                    val lng = call.argument<Double>("longitude")
                    val capturedAt = call.argument<String>("capturedAt") ?: LocationTrackingService.nowUtcIso()
                    if (eventId.isBlank() || inspectionId.isBlank() || lat == null || lng == null) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    trackingDb.insertPoint(
                        NativeTrackingPoint(
                            eventId = eventId,
                            inspectionId = inspectionId,
                            employeeId = employeeId,
                            latitude = lat,
                            longitude = lng,
                            accuracy = call.argument<Double>("accuracy"),
                            speed = call.argument<Double>("speed"),
                            heading = call.argument<Double>("heading"),
                            capturedAt = capturedAt,
                            status = call.argument<String>("status") ?: "ACTIVE",
                            source = call.argument<String>("source") ?: "flutter_gps"
                        )
                    )
                    result.success(true)
                }

                "flushNativeQueue" -> {
                    trackingExecutor.execute {
                        val res = TrackingApiUploader(trackingDb).flushAllPending()
                        runOnUiThread {
                            result.success(
                                mapOf(
                                    "ok" to res.ok,
                                    "uploadedCount" to res.uploadedCount,
                                    "remoteStopped" to res.remoteStopped,
                                    "pendingCount" to trackingDb.countPendingPoints(null)
                                )
                            )
                        }
                    }
                }

                "getTrackingStatus" -> {
                    val session = trackingDb.getSession()
                    result.success(
                        mapOf(
                            "isRunning" to LocationTrackingService.isRunning,
                            "activeInspectionId" to (session?.takeIf { it.isActive }?.inspectionId),
                            "employeeId" to session?.employeeId,
                            "fileNo" to session?.fileNo,
                            "startedAtMs" to session?.startedAtMs,
                            "autoStopAtMs" to session?.autoStopAtMs,
                            "pendingCount" to trackingDb.countPendingPoints(null),
                            "stopPendingSync" to (session?.stopPendingSync ?: false)
                        )
                    )
                }

                "isIgnoringBatteryOptimizations" -> {
                    val pm = getSystemService(POWER_SERVICE) as? PowerManager
                    val ignoring = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && pm != null) {
                        pm.isIgnoringBatteryOptimizations(packageName)
                    } else {
                        true
                    }
                    result.success(ignoring)
                }

                "requestIgnoreBatteryOptimizations" -> {
                    @SuppressLint("BatteryLife")
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        try {
                            val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                                data = Uri.parse("package:$packageName")
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    } else {
                        result.success(true)
                    }
                }

                else -> result.notImplemented()
            }
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == AUDIO_PERMISSION_REQUEST_CODE) {
            val resultCallback = pendingAudioPermissionResult
            pendingAudioPermissionResult = null
            if (grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED) {
                try {
                    resultCallback?.success(voiceRecorder.startRecording(pendingAudioFileNamePrefix))
                } catch (e: Exception) {
                    resultCallback?.error("RECORD_ERROR", e.message, null)
                }
            } else {
                resultCallback?.error(
                    "PERMISSION_DENIED",
                    "Microphone permission is required to record voice notes",
                    null
                )
            }
        }
    }

    override fun onDestroy() {
        if (::voiceRecorder.isInitialized) {
            voiceRecorder.release()
        }
        trackingExecutor.shutdown()
        super.onDestroy()
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)

        if (requestCode == PICK_FILE_REQUEST_CODE) {
            val resultCallback = pendingResult
            pendingResult = null

            if (resultCode != Activity.RESULT_OK || data?.data == null) {
                resultCallback?.success(null)
                return
            }

            val uri: Uri = data.data!!
            try {
                val meta = resolveDisplayName(uri)
                val safeName = meta.replace(Regex("[^a-zA-Z0-9._-]"), "_")
                val destFile = File(cacheDir, "${System.currentTimeMillis()}_$safeName")

                val input = contentResolver.openInputStream(uri)
                    ?: throw IllegalStateException("Unable to open selected file stream")
                input.use { stream ->
                    FileOutputStream(destFile).use { output ->
                        stream.copyTo(output)
                    }
                }

                resultCallback?.success(
                    mapOf(
                        "path" to destFile.absolutePath,
                        "name" to meta,
                        "size" to destFile.length()
                    )
                )
            } catch (e: Exception) {
                resultCallback?.error("READ_FAILED", e.message, null)
            }
        }
    }

    private fun resolveDisplayName(uri: Uri): String {
        var name = "evidence_file"
        contentResolver.query(uri, null, null, null, null)?.use { cursor ->
            val nameIndex = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
            if (nameIndex >= 0 && cursor.moveToFirst()) {
                val found = cursor.getString(nameIndex)
                if (!found.isNullOrBlank()) {
                    name = found
                }
            }
        }
        return name
    }
}
