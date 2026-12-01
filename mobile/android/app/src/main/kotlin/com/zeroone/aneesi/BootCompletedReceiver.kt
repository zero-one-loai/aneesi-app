package com.zeroone.aneesi

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class BootCompletedReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        if (intent?.action == Intent.ACTION_BOOT_COMPLETED) {
            ReminderScheduler.scheduleNextAzkarTick(context)
            ReminderScheduler.scheduleNextSalawatTick(context)
            ReminderScheduler.scheduleStoredAdhans(context)
        }
    }
}
