package com.zeroone.aneesi

import android.app.Service
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.provider.Settings
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.TextView

class AzkarOverlayService : Service() {

    companion object {
        const val EXTRA_TEXT = "extra_zikr_text"
        const val EXTRA_SOURCE = "extra_zikr_source"
        private const val AUTO_DISMISS_MS = 5000L
    }

    private var windowManager: WindowManager? = null
    private var overlayView: View? = null
    private val handler = Handler(Looper.getMainLooper())
    private val dismissRunnable = Runnable { removeOverlayAndStop() }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (!Settings.canDrawOverlays(this)) {
            stopSelf()
            return START_NOT_STICKY
        }

        val text = intent?.getStringExtra(EXTRA_TEXT)
            ?: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ"
        val source = intent?.getStringExtra(EXTRA_SOURCE) ?: ""

        showOverlay(text, source)
        return START_NOT_STICKY
    }

    private fun showOverlay(text: String, source: String) {
        removeOverlayViewOnly()
        handler.removeCallbacks(dismissRunnable)

        val wm = getSystemService(Context.WINDOW_SERVICE) as WindowManager
        windowManager = wm

        val layoutType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }

        val dp = { v: Int ->
            TypedValue.applyDimension(
                TypedValue.COMPLEX_UNIT_DIP,
                v.toFloat(),
                resources.displayMetrics
            ).toInt()
        }

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            layoutType,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.CENTER_HORIZONTAL
            y = dp(38)
        }

        val container = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(16), dp(14), dp(16), dp(14))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#FAF7F1"))
                cornerRadius = dp(16).toFloat()
                setStroke(dp(1), Color.parseColor("#D9D1C0"))
            }
            elevation = dp(6).toFloat()
        }

        val headerRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }

        val badgeView = TextView(this).apply {
            this.text = "أنيسي"
            setTextColor(Color.parseColor("#1B5E46"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f)
            setTypeface(null, Typeface.BOLD)
        }

        val sourceView = TextView(this).apply {
            this.text = if (source.isNotBlank()) "  •  $source" else ""
            setTextColor(Color.parseColor("#6B726D"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 11f)
        }

        headerRow.addView(badgeView)
        headerRow.addView(sourceView)

        val zikrView = TextView(this).apply {
            this.text = text
            setTextColor(Color.parseColor("#1C2420"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
            setTypeface(null, Typeface.BOLD)
            setPadding(0, dp(6), 0, 0)
            setLineSpacing(dp(4).toFloat(), 1.0f)
        }

        container.addView(headerRow)
        container.addView(zikrView)

        // Wrap container with horizontal screen margins
        val rootWrapper = LinearLayout(this).apply {
            setPadding(dp(14), 0, dp(14), 0)
            addView(
                container,
                LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT
                )
            )
            setOnClickListener { removeOverlayAndStop() }
        }

        overlayView = rootWrapper
        wm.addView(rootWrapper, params)

        // Automatically dismiss after 5 seconds if not tapped
        handler.postDelayed(dismissRunnable, AUTO_DISMISS_MS)
    }

    private fun removeOverlayViewOnly() {
        val view = overlayView ?: return
        try {
            windowManager?.removeViewImmediate(view)
        } catch (_: Exception) {
        }
        overlayView = null
    }

    private fun removeOverlayAndStop() {
        handler.removeCallbacks(dismissRunnable)
        removeOverlayViewOnly()
        stopSelf()
    }

    override fun onDestroy() {
        handler.removeCallbacks(dismissRunnable)
        removeOverlayViewOnly()
        super.onDestroy()
    }
}
