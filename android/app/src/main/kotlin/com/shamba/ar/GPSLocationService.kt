package com.shamba.ar

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.location.Location
import android.os.Looper
import androidx.core.app.ActivityCompat
import com.google.android.gms.location.*
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.EventChannel

/**
 * GPS Location Service for Hybrid AR + GNSS
 * Provides absolute positioning to complement AR's relative measurements
 */
class GPSLocationService(
    private val activity: Activity,
    private val methodChannel: MethodChannel,
    private val eventChannel: EventChannel
) {
    private var fusedLocationClient: FusedLocationProviderClient? = null
    private var locationCallback: LocationCallback? = null
    private var currentLocation: Location? = null
    private var eventSink: EventChannel.EventSink? = null

    init {
        fusedLocationClient = LocationServices.getFusedLocationProviderClient(activity)
        
        eventChannel.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                eventSink = events
            }

            override fun onCancel(arguments: Any?) {
                eventSink = null
            }
        })
    }

    /**
     * Start GPS tracking
     */
    fun startLocationUpdates(result: MethodChannel.Result) {
        if (!checkLocationPermissions()) {
            result.error("NO_PERMISSION", "Location permissions not granted", null)
            return
        }

        val locationRequest = LocationRequest.Builder(
            Priority.PRIORITY_HIGH_ACCURACY,
            1000  // Update every 1 second
        ).apply {
            setMinUpdateIntervalMillis(500)
            setMaxUpdateDelayMillis(2000)
        }.build()

        locationCallback = object : LocationCallback() {
            override fun onLocationResult(locationResult: LocationResult) {
                val location = locationResult.lastLocation
                if (location != null) {
                    currentLocation = location
                    
                    // Send to Flutter
                    eventSink?.success(
                        mapOf(
                            "latitude" to location.latitude,
                            "longitude" to location.longitude,
                            "altitude" to location.altitude,
                            "accuracy" to location.accuracy.toDouble(),
                            "bearing" to location.bearing.toDouble(),
                            "timestamp" to location.time
                        )
                    )
                }
            }
        }

        try {
            fusedLocationClient?.requestLocationUpdates(
                locationRequest,
                locationCallback!!,
                Looper.getMainLooper()
            )
            result.success(true)
        } catch (e: SecurityException) {
            result.error("SECURITY_ERROR", "Location access denied", e.message)
        }
    }

    /**
     * Stop GPS tracking
     */
    fun stopLocationUpdates(result: MethodChannel.Result) {
        locationCallback?.let {
            fusedLocationClient?.removeLocationUpdates(it)
        }
        result.success(true)
    }

    /**
     * Get current location
     */
    fun getCurrentLocation(result: MethodChannel.Result) {
        val location = currentLocation
        if (location != null) {
            result.success(
                mapOf(
                    "latitude" to location.latitude,
                    "longitude" to location.longitude,
                    "altitude" to location.altitude,
                    "accuracy" to location.accuracy.toDouble()
                )
            )
        } else {
            result.error("NO_LOCATION", "Location not available yet", null)
        }
    }

    /**
     * Check if location permissions are granted
     */
    private fun checkLocationPermissions(): Boolean {
        return ActivityCompat.checkSelfPermission(
            activity,
            Manifest.permission.ACCESS_FINE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
    }

    /**
     * Clean up resources
     */
    fun dispose() {
        locationCallback?.let {
            fusedLocationClient?.removeLocationUpdates(it)
        }
        locationCallback = null
        fusedLocationClient = null
    }
}
