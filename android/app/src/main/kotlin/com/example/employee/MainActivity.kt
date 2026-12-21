package com.example.employee

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.provider.OpenableColumns
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    companion object {
        private const val MEDIA_CHANNEL = "com.example.employee/media_picker"
        private const val VOICE_CHANNEL = "com.example.employee/voice_recorder"
        private const val PICK_FILE_REQUEST_CODE = 4091
        private const val AUDIO_PERMISSION_REQUEST_CODE = 4092
    }

    private var pendingResult: MethodChannel.Result? = null
    private var pendingAudioPermissionResult: MethodChannel.Result? = null
    private var pendingAudioFileNamePrefix: String = "voice_note"
    private lateinit var voiceRecorder: VoiceRecorderManager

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
