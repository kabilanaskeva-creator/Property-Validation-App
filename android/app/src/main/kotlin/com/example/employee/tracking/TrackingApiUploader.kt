package com.example.employee.tracking

import org.json.JSONArray
import org.json.JSONObject
import java.io.BufferedReader
import java.io.InputStreamReader
import java.io.OutputStreamWriter
import java.net.HttpURLConnection
import java.net.URL

data class UploadBatchResult(
    val ok: Boolean,
    val uploadedCount: Int = 0,
    val remoteStopped: Boolean = false,
    val error: String? = null
)

class TrackingApiUploader(private val db: TrackingDatabaseHelper) {

    companion object {
        private const val CONNECT_TIMEOUT_MS = 12000
        private const val READ_TIMEOUT_MS = 15000
        private val refreshLock = Any()
    }

    private fun serverRootFromBaseUrl(baseUrl: String): String {
        val clean = baseUrl.trim().trimEnd('/')
        return if (clean.endsWith("/api/v1")) {
            clean.removeSuffix("/api/v1")
        } else {
            clean.replace(Regex("/api(?:/v1)?$"), "")
        }
    }

    fun flushAllPending(): UploadBatchResult {
        var totalUploaded = 0
        var remoteStopped = false

        while (true) {
            val batch = db.getUnsyncedPoints(limit = 50)
            if (batch.isEmpty()) break

            val byInspection = batch.groupBy { it.inspectionId }
            var anyProgress = false

            for ((inspectionId, points) in byInspection) {
                val payload = JSONObject().apply {
                    put("inspectionId", inspectionId)
                    put("points", JSONArray().apply {
                        for (pt in points) {
                            put(JSONObject().apply {
                                put("latitude", pt.latitude)
                                put("longitude", pt.longitude)
                                if (pt.accuracy != null) put("accuracy", pt.accuracy)
                                if (pt.speed != null) put("speed", pt.speed)
                                if (pt.heading != null) put("heading", pt.heading)
                                put("capturedAt", pt.capturedAt)
                                put("eventId", pt.eventId)
                                put("source", pt.source)
                            })
                        }
                    })
                }

                val res = postJson("/api/tracking/location", payload)
                if (res.first in 200..299) {
                    db.markSyncedAndPrune(points.map { it.eventId })
                    totalUploaded += points.size
                    anyProgress = true
                    try {
                        val json = JSONObject(res.second)
                        val data = json.optJSONObject("data")
                        if (data?.optString("sessionStatus") == "STOPPED") {
                            remoteStopped = true
                        }
                    } catch (_: Exception) {
                    }
                } else if (res.first == 400 || res.first == 403 || res.first == 404 || res.first == 409) {
                    // Permanent rejection (e.g. tracking disabled or unowned inspection) — drop to avoid infinite loop
                    if (res.first == 404 || res.first == 409) {
                        remoteStopped = true
                    }
                    return UploadBatchResult(ok = false, uploadedCount = totalUploaded, remoteStopped = remoteStopped, error = res.second)
                } else {
                    return UploadBatchResult(ok = false, uploadedCount = totalUploaded, remoteStopped = remoteStopped, error = res.second)
                }
            }

            if (!anyProgress) break
        }

        // Sync pending stop event if offline when Submitted/Stopped happened
        val session = db.getSession()
        if (session != null && session.stopPendingSync && !session.isActive) {
            val stopBody = JSONObject().apply {
                put("inspectionId", session.inspectionId)
                if (session.stopLatitude != null && session.stopLongitude != null) {
                    put("latitude", session.stopLatitude)
                    put("longitude", session.stopLongitude)
                    if (session.stopAccuracy != null) put("accuracy", session.stopAccuracy)
                }
                if (!session.stoppedAtIso.isNullOrBlank()) {
                    put("stoppedAt", session.stoppedAtIso)
                    put("capturedAt", session.stoppedAtIso)
                }
                if (!session.stopEventId.isNullOrBlank()) put("eventId", session.stopEventId)
                put("reason", session.stopReason ?: "submitted")
                put("source", "android_fg_service")
            }
            val stopRes = postJson("/api/tracking/stop", stopBody)
            if (stopRes.first in 200..299) {
                db.upsertSession(session.copy(stopPendingSync = false))
            } else {
                return UploadBatchResult(ok = false, uploadedCount = totalUploaded, remoteStopped = remoteStopped, error = stopRes.second)
            }
        }

        return UploadBatchResult(ok = true, uploadedCount = totalUploaded, remoteStopped = remoteStopped)
    }

    fun postJson(path: String, body: JSONObject, allowRefresh: Boolean = true): Pair<Int, String> {
        val root = serverRootFromBaseUrl(db.getBaseUrl())
        val token = db.getAccessToken()
        var response = executePost("$root$path", body.toString(), token, cookie = null)
        if (response.first == 401 && allowRefresh) {
            if (refreshAccessToken(root)) {
                val freshToken = db.getAccessToken()
                response = executePost("$root$path", body.toString(), freshToken, cookie = null)
            }
        }
        return Pair(response.first, response.second)
    }

    private fun refreshAccessToken(root: String): Boolean {
        synchronized(refreshLock) {
            val cookie = db.getRefreshCookie() ?: return false
            val res = executePost("$root/api/v1/auth/refresh", "{}", null, cookie = "ya_refresh=$cookie")
            if (res.first !in 200..299) return false
            return try {
                val json = JSONObject(res.second)
                val data = json.optJSONObject("data") ?: return false
                val newToken = data.optString("accessToken", "")
                if (newToken.isNotBlank()) {
                    db.saveCredentials(null, newToken, res.third)
                    true
                } else {
                    false
                }
            } catch (_: Exception) {
                false
            }
        }
    }

    private fun executePost(
        urlStr: String,
        bodyJson: String,
        bearerToken: String?,
        cookie: String?
    ): Triple<Int, String, String?> {
        var conn: HttpURLConnection? = null
        return try {
            conn = (URL(urlStr).openConnection() as HttpURLConnection).apply {
                requestMethod = "POST"
                connectTimeout = CONNECT_TIMEOUT_MS
                readTimeout = READ_TIMEOUT_MS
                doOutput = true
                setRequestProperty("Content-Type", "application/json; charset=utf-8")
                setRequestProperty("Accept", "application/json")
                if (!bearerToken.isNullOrBlank()) {
                    setRequestProperty("Authorization", "Bearer $bearerToken")
                }
                if (!cookie.isNullOrBlank()) {
                    setRequestProperty("Cookie", cookie)
                }
            }
            OutputStreamWriter(conn.outputStream, Charsets.UTF_8).use { writer ->
                writer.write(bodyJson)
                writer.flush()
            }
            val code = conn.responseCode
            val stream = if (code in 200..299) conn.inputStream else conn.errorStream
            val responseText = stream?.let {
                BufferedReader(InputStreamReader(it, Charsets.UTF_8)).use { br -> br.readText() }
            } ?: ""

            val setCookies = conn.headerFields["Set-Cookie"] ?: conn.headerFields["set-cookie"]
            var newRefresh: String? = null
            if (setCookies != null) {
                val regex = Regex("ya_refresh=([^;,\\s]+)")
                for (sc in setCookies) {
                    val match = regex.find(sc)
                    if (match != null) {
                        newRefresh = match.groupValues[1]
                        break
                    }
                }
            }
            if (newRefresh != null) {
                db.saveCredentials(null, null, newRefresh)
            }
            Triple(code, responseText, newRefresh)
        } catch (e: Exception) {
            Triple(0, e.message ?: "Network error", null)
        } finally {
            conn?.disconnect()
        }
    }

}
