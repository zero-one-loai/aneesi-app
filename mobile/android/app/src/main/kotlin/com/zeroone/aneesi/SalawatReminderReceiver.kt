package com.zeroone.aneesi

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class SalawatReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        if (!ReminderScheduler.shouldMuteSalawatNow(context)) {
            val serviceIntent = Intent(context, SalawatSoundService::class.java)
            context.startService(serviceIntent)
        }
        ReminderScheduler.scheduleNextSalawatTick(context)
    }
}
