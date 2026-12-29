package com.example.employee.tracking

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import com.example.employee.MainActivity

class BootCompletedReceiver : BroadcastReceiver() {

    companion object {
        private const val RESUME_CHANNEL_ID = "live_tracking_resume"
        private const val RESUME_NOTIFICATION_ID = 7402
    }

    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        if (action != Intent.ACTION_BOOT_COMPLETED && action != Intent.ACTION_MY_PACKAGE_REPLACED) {
            return
        }

        val db = TrackingDatabaseHelper.getInstance(context)
        val session = db.getSession() ?: return
        if (!session.isActive) return
        if (System.currentTimeMillis() >= session.autoStopAtMs) {
            db.upsertSession(session.copy(isActive = false, stopReason = "auto_timeout"))
            return
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val granted = ContextCompat.checkSelfPermission(
                context,
                Manifest.permission.POST_NOTIFICATIONS
            ) == PackageManager.PERMISSION_GRANTED
            if (!granted) return
        }

        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                RESUME_CHANNEL_ID,
                "Site Visit Resume Reminders",
                NotificationManager.IMPORTANCE_HIGH
            )
            manager.createNotificationChannel(channel)
        }

        val reopenIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra("resumeInspectionId", session.inspectionId)
        }
        val pendingIntent = PendingIntent.getActivity(
            context,
            1,
            reopenIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val fileLabel = if (session.fileNo.isNotBlank()) session.fileNo else session.inspectionId
        val notification = NotificationCompat.Builder(context, RESUME_CHANNEL_ID)
            .setSmallIcon(context.applicationInfo.icon)
            .setContentTitle("Resume Site Visit Tracking")
            .setContentText("Tap to reopen the app and resume live GPS tracking for $fileLabel.")
            .setAutoCancel(true)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setContentIntent(pendingIntent)
            .build()

        manager.notify(RESUME_NOTIFICATION_ID, notification)
    }
}
