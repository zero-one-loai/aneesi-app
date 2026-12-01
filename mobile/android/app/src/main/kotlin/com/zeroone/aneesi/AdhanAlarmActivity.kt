package com.zeroone.aneesi

import android.app.Activity
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.util.TypedValue
import android.view.Gravity
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView

class AdhanAlarmActivity : Activity() {

    private val finishReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            finish()
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                    WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
            )
        }

        val prayerName = intent.getStringExtra(AdhanAlarmService.EXTRA_PRAYER_NAME) ?: "الصلاة"
        val locationName = intent.getStringExtra(AdhanAlarmService.EXTRA_LOCATION_NAME) ?: ""

        val dp = { v: Int ->
            TypedValue.applyDimension(
                TypedValue.COMPLEX_UNIT_DIP,
                v.toFloat(),
                resources.displayMetrics
            ).toInt()
        }

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setBackgroundColor(Color.parseColor("#101412"))
            setPadding(dp(28), dp(48), dp(28), dp(48))
        }

        val brandText = TextView(this).apply {
            text = "أنيسي"
            setTextColor(Color.parseColor("#4CA885"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 18f)
            setTypeface(null, Typeface.BOLD)
            gravity = Gravity.CENTER
        }

        val titleText = TextView(this).apply {
            text = "حان الآن موعد أذان $prayerName"
            setTextColor(Color.parseColor("#ECEFEA"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 28f)
            setTypeface(null, Typeface.BOLD)
            gravity = Gravity.CENTER
            setPadding(0, dp(22), 0, dp(10))
        }

        val locationText = TextView(this).apply {
            text = locationName
            setTextColor(Color.parseColor("#9CA6A0"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, dp(42))
        }

        val dismissBtn = Button(this).apply {
            text = "إيقاف الأذان"
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 17f)
            setTypeface(null, Typeface.BOLD)
            setPadding(dp(36), dp(14), dp(36), dp(14))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#1B5E46"))
                cornerRadius = dp(14).toFloat()
            }
            setOnClickListener {
                val stopIntent = Intent(this@AdhanAlarmActivity, AdhanAlarmService::class.java).apply {
                    action = AdhanAlarmService.ACTION_DISMISS
                }
                startService(stopIntent)
                finish()
            }
        }

        root.addView(brandText)
        root.addView(titleText)
        root.addView(locationText)
        root.addView(dismissBtn)
        setContentView(root)

        val filter = IntentFilter(AdhanAlarmService.ACTION_ADHAN_FINISHED)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(finishReceiver, filter, RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("UnspecifiedRegisterReceiverFlag")
            registerReceiver(finishReceiver, filter)
        }
    }

    override fun onDestroy() {
        try {
            unregisterReceiver(finishReceiver)
        } catch (_: Exception) {
        }
        super.onDestroy()
    }
}
