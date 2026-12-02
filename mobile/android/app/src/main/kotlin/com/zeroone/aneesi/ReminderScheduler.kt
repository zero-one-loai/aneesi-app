package com.zeroone.aneesi

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar

object ReminderScheduler {
    private const val PREFS_NAME = "aneesi_native_reminders"
    private const val KEY_AZKAR_ENABLED = "azkar_enabled"
    private const val KEY_AZKAR_INTERVAL_MIN = "azkar_interval_minutes"
    private const val KEY_AZKAR_JSON = "azkar_list_json"
    private const val KEY_AZKAR_INDEX = "azkar_next_index"
    private const val KEY_AZKAR_USE_AR = "azkar_use_ar"

    private const val KEY_QUIET_ENABLED = "quiet_hours_enabled"
    private const val KEY_QUIET_START_HOUR = "quiet_start_hour"
    private const val KEY_QUIET_END_HOUR = "quiet_end_hour"

    private const val KEY_SALAWAT_ENABLED = "salawat_enabled"
    private const val KEY_SALAWAT_INTERVAL_MIN = "salawat_interval_minutes"
    private const val KEY_SALAWAT_MUTE_NIGHT = "salawat_mute_at_night"

    private const val KEY_ADHAN_ENABLED = "adhan_enabled"
    private const val KEY_ADHAN_JSON = "adhan_prayers_json"
    private const val KEY_LOCATION_LABEL = "adhan_location_label"

    private const val REQ_AZKAR = 4100
    private const val REQ_SALAWAT = 4200
    private const val REQ_ADHAN_BASE = 5100

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun saveQuietHours(
        context: Context,
        enabled: Boolean,
        startHour: Int,
        endHour: Int
    ) {
        prefs(context).edit()
            .putBoolean(KEY_QUIET_ENABLED, enabled)
            .putInt(KEY_QUIET_START_HOUR, startHour.coerceIn(0, 23))
            .putInt(KEY_QUIET_END_HOUR, endHour.coerceIn(0, 23))
            .apply()
    }

    fun isWithinQuietHours(context: Context, forceCheckWindow: Boolean = false): Boolean {
        val p = prefs(context)
        if (!forceCheckWindow && !p.getBoolean(KEY_QUIET_ENABLED, true)) {
            return false
        }
        val start = p.getInt(KEY_QUIET_START_HOUR, 23)
        val end = p.getInt(KEY_QUIET_END_HOUR, 5)
        if (start == end) return false
        val hour = Calendar.getInstance().get(Calendar.HOUR_OF_DAY)
        return if (start > end) {
            hour >= start || hour < end
        } else {
            hour in start until end
        }
    }

    fun saveAndScheduleAzkar(
        context: Context,
        enabled: Boolean,
        intervalMinutes: Int,
        azkarJson: String,
        useArabic: Boolean
    ) {
        prefs(context).edit()
            .putBoolean(KEY_AZKAR_ENABLED, enabled)
            .putInt(KEY_AZKAR_INTERVAL_MIN, intervalMinutes.coerceAtLeast(5))
            .putString(KEY_AZKAR_JSON, azkarJson)
            .putBoolean(KEY_AZKAR_USE_AR, useArabic)
            .apply()

        if (enabled) {
            scheduleNextAzkarTick(context, intervalMinutes.coerceAtLeast(5))
        } else {
            cancelAzkar(context)
        }
    }

    fun scheduleNextAzkarTick(context: Context, intervalMinutes: Int? = null) {
        val p = prefs(context)
        if (!p.getBoolean(KEY_AZKAR_ENABLED, false)) return
        val mins = (intervalMinutes ?: p.getInt(KEY_AZKAR_INTERVAL_MIN, 10)).coerceAtLeast(5)
        val triggerAt = System.currentTimeMillis() + mins * 60_000L

        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, AzkarReminderReceiver::class.java)
        val pending = PendingIntent.getBroadcast(
            context,
            REQ_AZKAR,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        scheduleExactCompat(alarmManager, triggerAt, pending)
    }

    fun cancelAzkar(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, AzkarReminderReceiver::class.java)
        val pending = PendingIntent.getBroadcast(
            context,
            REQ_AZKAR,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        alarmManager.cancel(pending)
    }

    fun saveAndScheduleSalawat(
        context: Context,
        enabled: Boolean,
        intervalMinutes: Int,
        muteAtNight: Boolean
    ) {
        prefs(context).edit()
            .putBoolean(KEY_SALAWAT_ENABLED, enabled)
            .putInt(KEY_SALAWAT_INTERVAL_MIN, intervalMinutes.coerceAtLeast(15))
            .putBoolean(KEY_SALAWAT_MUTE_NIGHT, muteAtNight)
            .apply()

        if (enabled) {
            scheduleNextSalawatTick(context, intervalMinutes.coerceAtLeast(15))
        } else {
            cancelSalawat(context)
        }
    }

    fun shouldMuteSalawatNow(context: Context): Boolean {
        val p = prefs(context)
        val muteAtNight = p.getBoolean(KEY_SALAWAT_MUTE_NIGHT, true)
        if (!muteAtNight) return false
        return isWithinQuietHours(context, forceCheckWindow = true)
    }

    fun scheduleNextSalawatTick(context: Context, intervalMinutes: Int? = null) {
        val p = prefs(context)
        if (!p.getBoolean(KEY_SALAWAT_ENABLED, false)) return
        val mins = (intervalMinutes ?: p.getInt(KEY_SALAWAT_INTERVAL_MIN, 30)).coerceAtLeast(15)
        val triggerAt = System.currentTimeMillis() + mins * 60_000L

        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, SalawatReminderReceiver::class.java)
        val pending = PendingIntent.getBroadcast(
            context,
            REQ_SALAWAT,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        scheduleExactCompat(alarmManager, triggerAt, pending)
    }

    fun cancelSalawat(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, SalawatReminderReceiver::class.java)
        val pending = PendingIntent.getBroadcast(
            context,
            REQ_SALAWAT,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        alarmManager.cancel(pending)
    }

    fun nextZikrPayload(context: Context): Pair<String, String> {
        val p = prefs(context)
        val raw = p.getString(KEY_AZKAR_JSON, "[]") ?: "[]"
        val useAr = p.getBoolean(KEY_AZKAR_USE_AR, true)
        val arr = try {
            JSONArray(raw)
        } catch (_: Exception) {
            JSONArray()
        }
        if (arr.length() == 0) {
            return Pair(
                "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ",
                "متفق عليه"
            )
        }
        val idx = p.getInt(KEY_AZKAR_INDEX, 0) % arr.length()
        p.edit().putInt(KEY_AZKAR_INDEX, (idx + 1) % arr.length()).apply()
        val obj = arr.optJSONObject(idx) ?: JSONObject()
        val text = if (useAr) {
            obj.optString("ar", "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ")
        } else {
            obj.optString("en", obj.optString("ar", "SubhanAllah wa bihamdihi"))
        }
        val source = obj.optString("source", "")
        return Pair(text, source)
    }

    fun saveAndScheduleAdhan(
        context: Context,
        enabled: Boolean,
        locationLabel: String,
        prayersJson: String
    ) {
        prefs(context).edit()
            .putBoolean(KEY_ADHAN_ENABLED, enabled)
            .putString(KEY_LOCATION_LABEL, locationLabel)
            .putString(KEY_ADHAN_JSON, prayersJson)
            .apply()

        cancelAllAdhans(context)
        if (!enabled) return

        scheduleStoredAdhans(context)
    }

    fun scheduleStoredAdhans(context: Context) {
        val p = prefs(context)
        if (!p.getBoolean(KEY_ADHAN_ENABLED, false)) return
        val locationLabel = p.getString(KEY_LOCATION_LABEL, "") ?: ""
        val raw = p.getString(KEY_ADHAN_JSON, "[]") ?: "[]"
        val arr = try {
            JSONArray(raw)
        } catch (_: Exception) {
            JSONArray()
        }

        val now = System.currentTimeMillis()
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager

        for (i in 0 until arr.length().coerceAtMost(15)) {
            val obj = arr.optJSONObject(i) ?: continue
            val triggerAt = obj.optLong("triggerEpochMs", 0L)
            if (triggerAt <= now) continue

            val prayerName = obj.optString("name", "Prayer")
            val isFajr = obj.optBoolean("isFajr", false)

            val intent = Intent(context, AdhanAlarmReceiver::class.java).apply {
                putExtra(AdhanAlarmService.EXTRA_PRAYER_NAME, prayerName)
                putExtra(AdhanAlarmService.EXTRA_LOCATION_NAME, locationLabel)
                putExtra(AdhanAlarmService.EXTRA_IS_FAJR, isFajr)
            }
            val pending = PendingIntent.getBroadcast(
                context,
                REQ_ADHAN_BASE + i,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            scheduleExactCompat(alarmManager, triggerAt, pending)
        }
    }

    fun cancelAllAdhans(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        for (i in 0 until 15) {
            val intent = Intent(context, AdhanAlarmReceiver::class.java)
            val pending = PendingIntent.getBroadcast(
                context,
                REQ_ADHAN_BASE + i,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            alarmManager.cancel(pending)
        }
    }

    private fun scheduleExactCompat(
        alarmManager: AlarmManager,
        triggerAtMs: Long,
        pending: PendingIntent
    ) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !alarmManager.canScheduleExactAlarms()) {
            alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMs, pending)
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMs, pending)
        } else {
            alarmManager.setExact(AlarmManager.RTC_WAKEUP, triggerAtMs, pending)
        }
    }
}
