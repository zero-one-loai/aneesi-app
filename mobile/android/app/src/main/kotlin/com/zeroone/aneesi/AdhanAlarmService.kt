package com.zeroone.aneesi

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat

class AdhanAlarmService : Service() {

    companion object {
        const val ACTION_START = "com.zeroone.aneesi.ACTION_ADHAN_START"
        const val ACTION_DISMISS = "com.zeroone.aneesi.ACTION_ADHAN_DISMISS"
        const val ACTION_ADHAN_FINISHED = "com.zeroone.aneesi.ACTION_ADHAN_FINISHED"
        const val EXTRA_PRAYER_NAME = "extra_prayer_name"
        const val EXTRA_LOCATION_NAME = "extra_location_name"
        const val EXTRA_IS_FAJR = "extra_is_fajr"
        private const val CHANNEL_ID = "aneesi_adhan_alarm_channel"
        private const val NOTIF_ID = 7001
    }

    private var mediaPlayer: MediaPlayer? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_DISMISS) {
            stopPlayerAndFinish()
            return START_NOT_STICKY
        }

        val prayerName = intent?.getStringExtra(EXTRA_PRAYER_NAME) ?: "الصلاة"
        val locationName = intent?.getStringExtra(EXTRA_LOCATION_NAME) ?: ""
        val isFajr = intent?.getBooleanExtra(EXTRA_IS_FAJR, false) ?: false

        createChannel()

        val fullScreenIntent = Intent(this, AdhanAlarmActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            putExtra(EXTRA_PRAYER_NAME, prayerName)
            putExtra(EXTRA_LOCATION_NAME, locationName)
        }
        val fullScreenPending = PendingIntent.getActivity(
            this,
            1,
            fullScreenIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val dismissIntent = Intent(this, AdhanAlarmService::class.java).apply {
            action = ACTION_DISMISS
        }
        val dismissPending = PendingIntent.getService(
            this,
            2,
            dismissIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val notification = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle("أنيسي • حان وقت $prayerName")
            .setContentText(locationName)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setFullScreenIntent(fullScreenPending, true)
            .addAction(0, "إيقاف", dismissPending)
            .setOngoing(true)
            .build()

        startForeground(NOTIF_ID, notification)
        startActivity(fullScreenIntent)
        playAdhanAudio(isFajr)

        return START_NOT_STICKY
    }

    private fun playAdhanAudio(isFajr: Boolean) {
        releasePlayer()
        val rawRes = if (isFajr) R.raw.athan_fagr else R.raw.athan
        val player = MediaPlayer.create(this, rawRes)
        if (player == null) {
            stopPlayerAndFinish()
            return
        }
        player.setAudioAttributes(
            AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ALARM)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
        )
        player.setOnCompletionListener {
            stopPlayerAndFinish()
        }
        mediaPlayer = player
        player.start()
    }

    private fun stopPlayerAndFinish() {
        releasePlayer()
        sendBroadcast(Intent(ACTION_ADHAN_FINISHED).setPackage(packageName))
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    private fun releasePlayer() {
        try {
            mediaPlayer?.stop()
        } catch (_: Exception) {
        }
        try {
            mediaPlayer?.release()
        } catch (_: Exception) {
        }
        mediaPlayer = null
    }

    private fun createChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (nm.getNotificationChannel(CHANNEL_ID) == null) {
                val ch = NotificationChannel(
                    CHANNEL_ID,
                    "منبه الأذان",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "تنبيه أوقات الصلاة بصوت الأذان"
                    setSound(null, null)
                }
                nm.createNotificationChannel(ch)
            }
        }
    }

    override fun onDestroy() {
        releasePlayer()
        super.onDestroy()
    }
}
