package com.example.employee

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    companion object {
        private const val MEDIA_CHANNEL = "com.example.employee/media_picker"
        private const val PICK_FILE_REQUEST_CODE = 4091
    }

    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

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
