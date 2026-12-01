package com.zeroone.aneesi

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import io.flutter.plugin.common.EventChannel
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.sin

class CompassSensorStream(context: Context) : EventChannel.StreamHandler, SensorEventListener {

    private val sensorManager = context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private val rotationSensor: Sensor? = sensorManager.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
    private val accelSensor: Sensor? = sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
    private val magSensor: Sensor? = sensorManager.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)

    private var eventSink: EventChannel.EventSink? = null
    private val rotationMatrix = FloatArray(9)
    private val orientationAngles = FloatArray(3)
    private var lastAccel: FloatArray? = null
    private var lastMag: FloatArray? = null
    private var currentAccuracy: Int = SensorManager.SENSOR_STATUS_ACCURACY_MEDIUM

    // Circular smoothing state to prevent 359 <-> 0 wrap-around jumps
    private var smoothedSin = 0.0
    private var smoothedCos = 1.0
    private var hasInitialHeading = false

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        hasInitialHeading = false

        if (rotationSensor != null) {
            sensorManager.registerListener(this, rotationSensor, SensorManager.SENSOR_DELAY_UI)
        } else if (accelSensor != null && magSensor != null) {
            sensorManager.registerListener(this, accelSensor, SensorManager.SENSOR_DELAY_UI)
            sensorManager.registerListener(this, magSensor, SensorManager.SENSOR_DELAY_UI)
        } else {
            events?.success(
                mapOf(
                    "available" to false,
                    "heading" to 0.0,
                    "accuracy" to 0
                )
            )
        }
    }

    override fun onCancel(arguments: Any?) {
        sensorManager.unregisterListener(this)
        eventSink = null
    }

    override fun onSensorChanged(event: SensorEvent) {
        val sink = eventSink ?: return

        var azimuthDeg: Double? = null
        if (event.sensor.type == Sensor.TYPE_ROTATION_VECTOR) {
            SensorManager.getRotationMatrixFromVector(rotationMatrix, event.values)
            SensorManager.getOrientation(rotationMatrix, orientationAngles)
            azimuthDeg = Math.toDegrees(orientationAngles[0].toDouble())
        } else if (event.sensor.type == Sensor.TYPE_ACCELEROMETER) {
            lastAccel = event.values.clone()
        } else if (event.sensor.type == Sensor.TYPE_MAGNETIC_FIELD) {
            lastMag = event.values.clone()
        }

        if (azimuthDeg == null && lastAccel != null && lastMag != null) {
            if (SensorManager.getRotationMatrix(rotationMatrix, null, lastAccel, lastMag)) {
                SensorManager.getOrientation(rotationMatrix, orientationAngles)
                azimuthDeg = Math.toDegrees(orientationAngles[0].toDouble())
            }
        }

        val rawDeg = azimuthDeg ?: return
        val normalized = (rawDeg + 360.0) % 360.0
        val rad = Math.toRadians(normalized)

        if (!hasInitialHeading) {
            smoothedSin = sin(rad)
            smoothedCos = cos(rad)
            hasInitialHeading = true
        } else {
            val alpha = 0.16
            smoothedSin = smoothedSin + alpha * (sin(rad) - smoothedSin)
            smoothedCos = smoothedCos + alpha * (cos(rad) - smoothedCos)
        }

        val smoothDeg = (Math.toDegrees(atan2(smoothedSin, smoothedCos)) + 360.0) % 360.0
        sink.success(
            mapOf(
                "available" to true,
                "heading" to smoothDeg,
                "accuracy" to currentAccuracy
            )
        )
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {
        currentAccuracy = accuracy
    }
}
