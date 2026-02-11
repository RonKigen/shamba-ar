package com.shamba.ar

import android.util.Log

/**
 * JNI Bridge to C++ Measurement Engine
 * 
 * This wraps the native C++ measurement engine with Kotlin-friendly API.
 * The C++ engine handles:
 * - Ray-ground intersection (no depth needed)
 * - Tracking stability gating
 * - Area/perimeter calculation
 */
object MeasurementEngineJNI {
    
    private const val TAG = "MeasurementEngineJNI"
    
    // Native library
    init {
        try {
            System.loadLibrary("shamba_measurement_engine")
            Log.i(TAG, "Native measurement engine loaded successfully")
        } catch (e: UnsatisfiedLinkError) {
            Log.e(TAG, "Failed to load native library: ${e.message}")
        }
    }
    
    // Native engine handle
    private var nativeHandle: Long = 0L
    
    // === Lifecycle ===
    
    fun initialize() {
        if (nativeHandle != 0L) {
            Log.w(TAG, "Engine already initialized")
            return
        }
        
        nativeHandle = nativeCreate()
        Log.i(TAG, "Native engine initialized (handle: $nativeHandle)")
    }
    
    fun destroy() {
        if (nativeHandle == 0L) {
            return
        }
        
        nativeDestroy(nativeHandle)
        nativeHandle = 0L
        Log.i(TAG, "Native engine destroyed")
    }
    
    private fun checkInitialized() {
        if (nativeHandle == 0L) {
            throw IllegalStateException("Measurement engine not initialized")
        }
    }
    
    // === Tracking State ===
    
    fun setTrackingState(state: MeasurementTrackingState) {
        checkInitialized()
        setTrackingState(nativeHandle, state.ordinal)
    }
    
    fun isTrackingStable(): Boolean {
        checkInitialized()
        return isTrackingStable(nativeHandle)
    }
    
    fun updateTrackingStability(deltaTime: Float) {
        checkInitialized()
        updateTrackingStability(nativeHandle, deltaTime)
    }
    
    // === Hit Testing ===
    
    /**
     * Perform ground-plane hit test using ray intersection
     * Returns null if no hit (ray parallel or pointing up)
     */
    fun hitTestGround(
        cameraPose: FloatArray,      // [tx, ty, tz, qx, qy, qz, qw]
        cameraIntrinsics: FloatArray, // [fx, fy, cx, cy]
        screenX: Float,
        screenY: Float,
        screenWidth: Float,
        screenHeight: Float
    ): FloatArray? {
        checkInitialized()
        
        if (cameraPose.size != 7) {
            throw IllegalArgumentException("Camera pose must have 7 elements (tx, ty, tz, qx, qy, qz, qw)")
        }
        
        if (cameraIntrinsics.size != 4) {
            throw IllegalArgumentException("Camera intrinsics must have 4 elements (fx, fy, cx, cy)")
        }
        
        return hitTestGround(
            nativeHandle,
            cameraPose,
            cameraIntrinsics,
            screenX,
            screenY,
            screenWidth,
            screenHeight
        )
    }
    
    // === Ground Reference ===
    
    fun setGroundReference(point: FloatArray) {
        checkInitialized()
        
        if (point.size != 3) {
            throw IllegalArgumentException("Point must have 3 elements (x, y, z)")
        }
        
        setGroundReference(nativeHandle, point)
    }
    
    fun hasGroundReference(): Boolean {
        checkInitialized()
        return hasGroundReference(nativeHandle)
    }
    
    // === Measurement Points ===
    
    fun addPoint(point: FloatArray) {
        checkInitialized()
        
        if (point.size != 3) {
            throw IllegalArgumentException("Point must have 3 elements (x, y, z)")
        }
        
        addPoint(nativeHandle, point)
    }
    
    fun removeLastPoint() {
        checkInitialized()
        removeLastPoint(nativeHandle)
    }
    
    fun clearPoints() {
        checkInitialized()
        clearPoints(nativeHandle)
    }
    
    fun getPointCount(): Int {
        checkInitialized()
        return getPointCount(nativeHandle)
    }
    
    // === Area & Perimeter ===
    
    fun calculateArea(): Float {
        checkInitialized()
        return calculateArea(nativeHandle)
    }
    
    fun calculatePerimeter(): Float {
        checkInitialized()
        return calculatePerimeter(nativeHandle)
    }
    
    // === Native Methods ===
    
    private external fun nativeCreate(): Long
    private external fun nativeDestroy(handle: Long)
    
    private external fun setTrackingState(handle: Long, state: Int)
    private external fun isTrackingStable(handle: Long): Boolean
    private external fun updateTrackingStability(handle: Long, deltaTime: Float)
    
    private external fun hitTestGround(
        handle: Long,
        cameraPose: FloatArray,
        cameraIntrinsics: FloatArray,
        screenX: Float,
        screenY: Float,
        screenWidth: Float,
        screenHeight: Float
    ): FloatArray?
    
    private external fun setGroundReference(handle: Long, point: FloatArray)
    private external fun hasGroundReference(handle: Long): Boolean
    
    private external fun addPoint(handle: Long, point: FloatArray)
    private external fun removeLastPoint(handle: Long)
    private external fun clearPoints(handle: Long)
    private external fun getPointCount(handle: Long): Int
    
    private external fun calculateArea(handle: Long): Float
    private external fun calculatePerimeter(handle: Long): Float
}

// Tracking state enum for native engine (matches C++)
enum class MeasurementTrackingState {
    STOPPED,
    PAUSED,
    TRACKING
}
