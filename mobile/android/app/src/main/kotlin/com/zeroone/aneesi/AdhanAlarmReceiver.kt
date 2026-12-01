package com.zeroone.aneesi

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build

class AdhanAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val serviceIntent = Intent(context, AdhanAlarmService::class.java).apply {
            action = AdhanAlarmService.ACTION_START
            putExtra(
                AdhanAlarmService.EXTRA_PRAYER_NAME,
                intent?.getStringExtra(AdhanAlarmService.EXTRA_PRAYER_NAME) ?: "الصلاة"
            )
            putExtra(
                AdhanAlarmService.EXTRA_LOCATION_NAME,
                intent?.getStringExtra(AdhanAlarmService.EXTRA_LOCATION_NAME) ?: ""
            )
            putExtra(
                AdhanAlarmService.EXTRA_IS_FAJR,
                intent?.getBooleanExtra(AdhanAlarmService.EXTRA_IS_FAJR, false) ?: false
            )
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.startForegroundService(serviceIntent)
        } else {
            context.startService(serviceIntent)
        }
    }
}
