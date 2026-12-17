package com.example.campus_report

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private data class ReportUpdate(val id: String, val status: String)

    private var notificationBridge: MethodChannel? = null
    private val pendingUpdates = mutableListOf<ReportUpdate>()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        notificationBridge = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, BRIDGE_NAME)
        notificationBridge?.setMethodCallHandler { call, result ->
            if (call.method != "show") {
                result.notImplemented()
                return@setMethodCallHandler
            }

            val id = call.argument<String>("id")
            val status = call.argument<String>("status")
            if (id == null || status == null) {
                result.error("INVALID_REPORT", "A report ID and status are required.", null)
                return@setMethodCallHandler
            }

            showReportUpdate(ReportUpdate(id, status))
            result.success(null)
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        notificationBridge?.setMethodCallHandler(null)
        notificationBridge = null
        pendingUpdates.clear()
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun showReportUpdate(update: ReportUpdate) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED
        ) {
            postReportUpdate(update)
            return
        }

        if (getPreferences(MODE_PRIVATE).getBoolean(PERMISSION_DECIDED, false)) return
        pendingUpdates.add(update)
        if (pendingUpdates.size == 1) {
            requestPermissions(
                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                NOTIFICATION_PERMISSION_REQUEST,
            )
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != NOTIFICATION_PERMISSION_REQUEST) return

        val decision = grantResults.firstOrNull()
        if (decision != null) {
            getPreferences(MODE_PRIVATE).edit().putBoolean(PERMISSION_DECIDED, true).apply()
        }
        if (decision == PackageManager.PERMISSION_GRANTED) {
            pendingUpdates.forEach(::postReportUpdate)
        }
        pendingUpdates.clear()
    }

    @Suppress("DEPRECATION")
    private fun postReportUpdate(update: ReportUpdate) {
        val manager = getSystemService(NotificationManager::class.java) ?: return
        if (!manager.areNotificationsEnabled()) return

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(CHANNEL_ID, "Status laporan", NotificationManager.IMPORTANCE_HIGH),
            )
            Notification.Builder(this, CHANNEL_ID)
        } else {
            Notification.Builder(this)
                .setPriority(Notification.PRIORITY_HIGH)
                .setDefaults(Notification.DEFAULT_SOUND)
        }

        val launchIntent = Intent(this, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        val contentIntent = PendingIntent.getActivity(this, 0, launchIntent, PendingIntent.FLAG_IMMUTABLE)
        val notification = builder
            .setSmallIcon(R.drawable.ic_report_notification)
            .setContentTitle("CampusReport")
            .setContentText("Laporan ${update.id} · ${update.status}")
            .setContentIntent(contentIntent)
            .setAutoCancel(true)
            .build()

        try {
            manager.notify("${update.id}:${update.status}", 0, notification)
        } catch (_: SecurityException) {
            // Android can revoke permission between the check and delivery.
        }
    }

    private companion object {
        const val BRIDGE_NAME = "campus_report/report_notifications"
        const val CHANNEL_ID = "report_updates"
        const val NOTIFICATION_PERMISSION_REQUEST = 4109
        const val PERMISSION_DECIDED = "report_notification_permission_decided"
    }
}
