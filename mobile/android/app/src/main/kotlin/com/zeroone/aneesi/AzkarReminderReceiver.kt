package com.zeroone.aneesi

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Settings

class AzkarReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        if (!ReminderScheduler.isWithinQuietHours(context) &&
            Settings.canDrawOverlays(context)
        ) {
            val (text, source) = ReminderScheduler.nextZikrPayload(context)
            val serviceIntent = Intent(context, AzkarOverlayService::class.java).apply {
                putExtra(AzkarOverlayService.EXTRA_TEXT, text)
                putExtra(AzkarOverlayService.EXTRA_SOURCE, source)
            }
            context.startService(serviceIntent)
        }
        ReminderScheduler.scheduleNextAzkarTick(context)
    }
}
