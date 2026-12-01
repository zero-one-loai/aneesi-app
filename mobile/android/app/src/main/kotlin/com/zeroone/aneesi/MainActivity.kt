package com.zeroone.aneesi

import android.Manifest
import android.app.AlarmManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {

    companion object {
        private const val CHANNEL = "com.zeroone.aneesi/reminders"
        private const val COMPASS_CHANNEL = "com.zeroone.aneesi/compass"
        private const val REQ_NOTIF = 9001
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, COMPASS_CHANNEL)
            .setStreamHandler(CompassSensorStream(this))

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "checkPermissions" -> {
                        val overlayGranted = Settings.canDrawOverlays(this)
                        val notificationsGranted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            ContextCompat.checkSelfPermission(
                                this,
                                Manifest.permission.POST_NOTIFICATIONS
                            ) == PackageManager.PERMISSION_GRANTED
                        } else {
                            true
                        }
                        val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
                        val exactAlarmGranted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                            alarmManager.canScheduleExactAlarms()
                        } else {
                            true
                        }
                        result.success(
                            mapOf(
                                "overlayGranted" to overlayGranted,
                                "notificationsGranted" to notificationsGranted,
                                "exactAlarmGranted" to exactAlarmGranted
                            )
                        )
                    }

                    "requestOverlayPermission" -> {
                        val intent = Intent(
                            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                            Uri.parse("package:$packageName")
                        )
                        startActivity(intent)
                        result.success(true)
                    }

                    "requestNotificationPermission" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            ActivityCompat.requestPermissions(
                                this,
                                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                REQ_NOTIF
                            )
                        }
                        result.success(true)
                    }

                    "requestExactAlarmPermission" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                            val intent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                                data = Uri.parse("package:$packageName")
                            }
                            startActivity(intent)
                        }
                        result.success(true)
                    }

                    "configureAzkarReminder" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        val intervalMinutes = call.argument<Int>("intervalMinutes") ?: 10
                        val azkarJson = call.argument<String>("azkarJson") ?: "[]"
                        val useArabic = call.argument<Boolean>("useArabic") ?: true
                        ReminderScheduler.saveAndScheduleAzkar(
                            this,
                            enabled,
                            intervalMinutes,
                            azkarJson,
                            useArabic
                        )
                        result.success(true)
                    }

                    "configureQuietHours" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: true
                        val startHour = call.argument<Int>("startHour") ?: 23
                        val endHour = call.argument<Int>("endHour") ?: 5
                        ReminderScheduler.saveQuietHours(this, enabled, startHour, endHour)
                        result.success(true)
                    }

                    "configureSalawatReminder" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        val intervalMinutes = call.argument<Int>("intervalMinutes") ?: 30
                        val muteAtNight = call.argument<Boolean>("muteAtNight") ?: true
                        ReminderScheduler.saveAndScheduleSalawat(
                            this,
                            enabled,
                            intervalMinutes,
                            muteAtNight
                        )
                        result.success(true)
                    }

                    "previewSalawatSound" -> {
                        startService(Intent(this, SalawatSoundService::class.java))
                        result.success(true)
                    }

                    "previewAzkarOverlay" -> {
                        if (!Settings.canDrawOverlays(this)) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        val text = call.argument<String>("text")
                            ?: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ"
                        val source = call.argument<String>("source") ?: ""
                        val intent = Intent(this, AzkarOverlayService::class.java).apply {
                            putExtra(AzkarOverlayService.EXTRA_TEXT, text)
                            putExtra(AzkarOverlayService.EXTRA_SOURCE, source)
                        }
                        startService(intent)
                        result.success(true)
                    }

                    "scheduleAdhanAlarms" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        val locationLabel = call.argument<String>("locationLabel") ?: ""
                        val prayersJson = call.argument<String>("prayersJson") ?: "[]"
                        ReminderScheduler.saveAndScheduleAdhan(
                            this,
                            enabled,
                            locationLabel,
                            prayersJson
                        )
                        result.success(true)
                    }

                    "previewAdhanAlarm" -> {
                        val prayerName = call.argument<String>("prayerName") ?: "الظهر"
                        val locationLabel = call.argument<String>("locationLabel") ?: ""
                        val isFajr = call.argument<Boolean>("isFajr") ?: false
                        val intent = Intent(this, AdhanAlarmService::class.java).apply {
                            action = AdhanAlarmService.ACTION_START
                            putExtra(AdhanAlarmService.EXTRA_PRAYER_NAME, prayerName)
                            putExtra(AdhanAlarmService.EXTRA_LOCATION_NAME, locationLabel)
                            putExtra(AdhanAlarmService.EXTRA_IS_FAJR, isFajr)
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            startForegroundService(intent)
                        } else {
                            startService(intent)
                        }
                        result.success(true)
                    }

                    else -> result.notImplemented()
                }
            }
    }
}
