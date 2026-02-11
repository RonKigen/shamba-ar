package com.shamba.ar

import android.app.Activity
import android.content.Context
import com.google.ar.core.*
import com.google.ar.core.exceptions.*
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.*

/**
 * ARCore Native Module for ShambaAR
 * 
 * This is the core AR engine that provides:
 * - World tracking (6DoF)
 * - Plane detection
 * - Anchor management
 * - Camera pose estimation
 * - Depth sensing
 * 
 * ARCore is the heart of ShambaAR - it provides ground truth for all measurements
 */
class ARCoreModule : FlutterPlugin, ActivityAware, MethodChannel.MethodCallHandler {

    private var channel: MethodChannel? = null
    private var eventChannel: EventChannel? = null
    private var activity: Activity? = null
    private var arSession: Session? = null
    private var config: Config? = null

    // AR state
    private val anchors = mutableListOf<Anchor>()
    private val points = mutableListOf<FloatArray>()
    private var isTracking = false
    private var eventSink: EventChannel.EventSink? = null
    private var groundPlaneAnchor: Anchor? = null
    private var groundPlaneSet = false
    
    // Thread safety lock for shared state
    private val arStateLock = Any()
    
    // Critical: Hit test throttling to prevent ARCore overload
    private var lastHitTestTime = 0L
    private val hitTestThrottle = 400L // 400ms minimum between hit tests
    
    // Tracking stability requirements
    private var trackingStableStart = 0L
    private val requiredStableTime = 2000L // 2 seconds of stable tracking required
    
    // Anchor age tracking for accuracy
    private data class AnchorMetadata(
        val anchor: Anchor,
        val creationTime: Long = System.currentTimeMillis()
    )
    private val anchorMetadata = mutableMapOf<Anchor, AnchorMetadata>()
    
    // THREAD SAFETY: Cache the latest frame to avoid conflicts with ARSceneView render loop
    @Volatile
    private var cachedFrame: Frame? = null
    private var lastFrameTime = 0L
    
    // DEPTH API READINESS: Track if depth is actually available (not just "supported")
    private var isDepthAvailable = false
    private var depthSupported = false // Device claims support
    private var depthActuallyWorking = false // Depth images are actually being generated
    
    // Drift detection - Track anchor distances over time
    private data class AnchorPair private constructor(
        val a: Anchor,
        val b: Anchor
    ) {
        companion object {
            fun of(a1: Anchor, a2: Anchor): AnchorPair {
                return if (System.identityHashCode(a1) <= System.identityHashCode(a2)) {
                    AnchorPair(a1, a2)
                } else {
                    AnchorPair(a2, a1)
                }
            }
        }
    }
    private val baselineDistances = mutableMapOf<AnchorPair, Float>()
    private var driftCheckInterval = 3000L  // Check every 3 seconds
    private var lastDriftCheck = 0L
    
    // ARSceneView handles frame updates automatically with proper GL context

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(binding.binaryMessenger, "com.shamba.ar/arcore")
        channel?.setMethodCallHandler(this)

        eventChannel = EventChannel(binding.binaryMessenger, "com.shamba.ar/arcore/events")
        eventChannel?.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                eventSink = events
            }

            override fun onCancel(arguments: Any?) {
                eventSink = null
            }
        })
        
        // Register ARCore camera view factory with proper session reference
        binding.platformViewRegistry.registerViewFactory(
            "com.shamba.ar/arcore_view",
            ARCoreViewFactory { arSession }  // Pass session lazily
        )
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        eventChannel?.setStreamHandler(null)
        eventChannel = null
        
        // MEMORY LEAK FIX: Explicitly detach all anchors before closing session
        synchronized(arStateLock) {
            anchors.forEach { anchor ->
                try {
                    anchor.detach()
                } catch (e: Exception) {
                    android.util.Log.w("ARCoreModule", "Error detaching anchor: ${e.message}")
                }
            }
            anchors.clear()
            anchorMetadata.clear()
            points.clear()
            
            groundPlaneAnchor?.detach()
            groundPlaneAnchor = null
        }
        
        // Clean up AR session
        arSession?.close()
        arSession = null
        cachedFrame = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivity() {
        activity = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "initializeAR" -> initializeAR(result)
            "startTracking" -> startTracking(result)
            "stopTracking" -> stopTracking(result)
            "addPoint" -> addPoint(call.arguments, result)
            "removeLastPoint" -> removeLastPoint(result)
            "getTrackingState" -> getTrackingState(result)
            "getPlaneDetection" -> getPlaneDetection(result)
            "calibrate" -> calibrate(result)
            "setGroundReference" -> setGroundReference(result)
            "isGroundReferenceSet" -> isGroundReferenceSet(result)
            "getMeasurementReadiness" -> getMeasurementReadiness(result)
            "getCollectedPoints" -> getCollectedPoints(result)
            "getProjectedPoints" -> getProjectedPoints(call.arguments, result)
            "getCameraPosition" -> getCameraPosition(result)
            "dispose" -> dispose(result)
            else -> result.notImplemented()
        }
    }

    /**
     * Initialize ARCore session
     */
    private fun initializeAR(result: MethodChannel.Result) {
        val currentActivity = activity
        if (currentActivity == null) {
            result.error("NO_ACTIVITY", "Activity not available", null)
            return
        }

        try {
            // Check if ARCore is supported
            val availability = ArCoreApk.getInstance().checkAvailability(currentActivity)
            if (availability.isTransient) {
                // Continue to check availability after a short delay
                result.error("AR_TRANSIENT", "ARCore availability is transient", null)
                return
            }

            if (!availability.isSupported) {
                result.error("AR_NOT_SUPPORTED", "ARCore is not supported on this device", null)
                return
            }

            // Create AR session
            arSession = Session(currentActivity)

            // Configure session
            config = Config(arSession).apply {
                // CRITICAL: Land measurement requires HORIZONTAL planes only
                // Vertical planes (walls) cause incorrect measurements
                planeFindingMode = Config.PlaneFindingMode.HORIZONTAL
                
                // FIX A: Enable AUTOMATIC depth for outdoor shamba environments
                // Depth helps ARCore "see" uniform-textured surfaces (soil, grass)
                // STEP 1: Check device support before enabling
                depthSupported = arSession?.isDepthModeSupported(Config.DepthMode.AUTOMATIC) == true
                if (depthSupported) {
                    depthMode = Config.DepthMode.AUTOMATIC
                    android.util.Log.i("ARCoreModule", "✅ Depth mode AUTOMATIC enabled (device supports it)")
                } else {
                    depthMode = Config.DepthMode.DISABLED
                    android.util.Log.w("ARCoreModule", "⚠️ Depth mode DISABLED (device does not support)")
                }

                // FIX B: Enable instant placement for irregular outdoor terrain
                // Allows measurements before formal plane detection completes
                // Uses hardware's best guess for quick outdoor measurements
                instantPlacementMode = Config.InstantPlacementMode.LOCAL_Y_UP

                // CRITICAL: Focus mode for outdoor environments
                // AUTO focus works best for farms with varying distances
                focusMode = Config.FocusMode.AUTO

                // Update mode - always use latest frame to prevent lag
                updateMode = Config.UpdateMode.LATEST_CAMERA_IMAGE

                // Light estimation for outdoor lighting conditions
                lightEstimationMode = Config.LightEstimationMode.AMBIENT_INTENSITY
            }

            arSession?.configure(config)

            val sessionId = UUID.randomUUID().toString()

            result.success(
                mapOf(
                    "sessionId" to sessionId,
                    "isSupported" to true
                )
            )
        } catch (e: UnavailableArcoreNotInstalledException) {
            result.error("AR_NOT_INSTALLED", "ARCore not installed", e.message)
        } catch (e: UnavailableUserDeclinedInstallationException) {
            result.error("AR_USER_DECLINED", "User declined ARCore installation", e.message)
        } catch (e: UnavailableApkTooOldException) {
            result.error("AR_APK_TOO_OLD", "ARCore APK too old", e.message)
        } catch (e: UnavailableSdkTooOldException) {
            result.error("AR_SDK_TOO_OLD", "SDK too old for ARCore", e.message)
        } catch (e: Exception) {
            result.error("AR_INIT_ERROR", "Failed to initialize AR", e.message)
        }
    }

    /**
     * Start AR tracking
     */
    private fun startTracking(result: MethodChannel.Result) {
        synchronized(arStateLock) {
            try {
                val session = arSession
                if (session == null) {
                    android.util.Log.e("ARCoreModule", "❌ startTracking: Session is null!")
                    result.error("NO_SESSION", "AR session not initialized", null)
                    return
                }
                
                android.util.Log.d("ARCoreModule", "▶️ Starting AR tracking...")
                session.resume()
                isTracking = true
                
                // Reset tracking stability timer
                trackingStableStart = 0L
                lastHitTestTime = 0L // Allow immediate hit test after stability period
                
                // DEPTH API: Reset readiness flags (depth needs warm-up time after resume)
                isDepthAvailable = false
                depthActuallyWorking = false
                
                // Clear stale frame cache
                cachedFrame = null
                lastFrameTime = 0L
                
                android.util.Log.d("ARCoreModule", "✅ AR tracking started successfully")
                
                result.success(true)

                sendEvent(
                    AREventType.TRACKING_STATE_CHANGED,
                    mapOf("state" to TrackingState.TRACKING.ordinal)
                )
            } catch (e: Exception) {
                android.util.Log.e("ARCoreModule", "❌ Failed to start tracking: ${e.message}", e)
                result.error("TRACKING_ERROR", "Failed to start tracking: ${e.message}", null)
            }
        }
    }

    /**
     * Stop AR tracking
     */
    private fun stopTracking(result: MethodChannel.Result) {
        synchronized(arStateLock) {
            try {
                val session = arSession
                if (session == null) {
                    android.util.Log.w("ARCoreModule", "⚠️ stopTracking: Session already null")
                    result.success(null)
                    return
                }
                
                android.util.Log.d("ARCoreModule", "⏸️ Stopping AR tracking...")
                
                // ARSceneView handles frame management automatically
                session.pause()
                isTracking = false
                
                // Clear frame cache
                cachedFrame = null
                
                android.util.Log.d("ARCoreModule", "✅ AR tracking stopped successfully")
                
                result.success(null)

                sendEvent(
                    AREventType.TRACKING_STATE_CHANGED,
                    mapOf("state" to TrackingState.STOPPED.ordinal)
                )
            } catch (e: Exception) {
                android.util.Log.e("ARCoreModule", "❌ Failed to stop tracking: ${e.message}", e)
                result.error("STOP_ERROR", "Failed to stop tracking", e.message)
            }
        }
    }

    /**
     * Add a point at current camera position with anchor
     * CRITICAL FIXES: Throttling and gating to prevent ARCore overload death loop
     */
    private fun addPoint(args: Any?, result: MethodChannel.Result) {
        synchronized(arStateLock) {
            val session = arSession
            if (session == null) {
                result.error("NO_SESSION", "AR session not initialized", null)
                return
            }

            val currentTime = System.currentTimeMillis()

            // RULE #1: THROTTLE hit tests to prevent overload
            if (currentTime - lastHitTestTime < hitTestThrottle) {
                result.error("HIT_TEST_THROTTLED", "Please wait between measurements (prevents AR overload)", null)
                return
            }

            try {
                // THREAD SAFETY FIX: Use cached frame if available (updated by ARSceneView)
                // Only call update() if no cached frame or frame is stale (>100ms old)
                val currentTime = System.currentTimeMillis()
                val frame = if (cachedFrame != null && (currentTime - lastFrameTime) < 100) {
                    cachedFrame!!
                } else {
                    // Need fresh frame - call update() carefully
                    session.update().also { 
                        cachedFrame = it
                        lastFrameTime = currentTime
                    }
                }
                val camera = frame.camera
                
                // STEP 3: Check if depth is actually ready (CRITICAL - prevents "Invalid depth" spam)
                // Depth needs ~2-3 seconds to initialize after tracking starts
                if (depthSupported && !depthActuallyWorking) {
                    try {
                        frame.acquireDepthImage16Bits().use { depthImage ->
                            if (depthImage != null) {
                                depthActuallyWorking = true
                                isDepthAvailable = true
                                android.util.Log.i("ARCoreModule", "✅ Depth image ready! Depth hit tests now available")
                            }
                        }
                    } catch (e: Exception) {
                        // Depth not ready yet - this is NORMAL in first ~2 seconds
                        isDepthAvailable = false
                    }
                } else if (depthActuallyWorking) {
                    // Verify depth is still available (can fail in low light, fast motion)
                    try {
                        frame.acquireDepthImage16Bits().use { depthImage ->
                            isDepthAvailable = (depthImage != null)
                        }
                    } catch (e: Exception) {
                        isDepthAvailable = false
                    }
                }

                // RULE #2: NEVER hit-test unless tracking is TRACKING (not PAUSED/STOPPED)
                if (camera.trackingState != TrackingState.TRACKING) {
                    when (camera.trackingState) {
                        TrackingState.STOPPED -> {
                            result.error("NOT_TRACKING", "Lost tracking. Point camera at textured surfaces with good lighting", null)
                        }
                        TrackingState.PAUSED -> {
                            result.error("TRACKING_PAUSED", "Move camera slowly to find visual features", null)
                        }
                        else -> {
                            result.error("TRACKING_UNSTABLE", "Tracking state unstable", null)
                        }
                    }
                    return
                }

                // Track when stable tracking begins
                if (trackingStableStart == 0L) {
                    trackingStableStart = currentTime
                }

                // RULE #3: Require minimum stability time
                val stabilityTime = currentTime - trackingStableStart
                if (stabilityTime < requiredStableTime) {
                    result.error("TRACKING_STABILIZING", "Stabilizing tracking... ${(requiredStableTime - stabilityTime) / 1000}s remaining", null)
                    return
                }

                // RULE #4: Check for plane detection (but don't fail immediately)
                // FIX C: In outdoor shamba, planes may not form on irregular terrain
                // We'll try planes first, then fall back to depth-based hit test
                val allPlanes = session.getAllTrackables(Plane::class.java)
                val activePlanes = allPlanes.filter { it.trackingState == TrackingState.TRACKING }
                val hasPlanesAvailable = activePlanes.isNotEmpty()

                // Record throttling timestamp BEFORE hit test
                lastHitTestTime = currentTime

                // Get screen coordinates from Flutter or use screen center
                val argsMap = args as? Map<*, *>
                val screenX = (argsMap?.get("x") as? Number)?.toFloat() ?: run {
                    // Default to screen center
                    val intrinsics = camera.textureIntrinsics
                    intrinsics.imageDimensions[0] / 2f
                }
                val screenY = (argsMap?.get("y") as? Number)?.toFloat() ?: run {
                    val intrinsics = camera.textureIntrinsics
                    intrinsics.imageDimensions[1] / 2f
                }

                // FIX C: Dual-strategy hit test for outdoor shamba environments
                // STEP 4: Use depth ONLY if actually available - prevents "Invalid depth" errors
                // Strategy 1: Plane-based (always safe, works on all devices)
                // Strategy 2: Depth-based (ONLY if depth is ready - prevents spam)
                
                val hits = try {
                    if (!isDepthAvailable && !hasPlanesAvailable) {
                        // CRITICAL: If depth not ready AND no planes, warn user
                        result.error(
                            "SURFACE_NOT_READY",
                            "Still scanning... Move camera slowly over textured ground. ${if (depthSupported) "Depth initializing..." else ""}",
                            null
                        )
                        return
                    }
                    
                    // Hit test will automatically use available methods:
                    // - Plane hits (if planes detected)
                    // - Depth hits (if depth ready)
                    // - Instant placement (always available as fallback)
                    frame.hitTest(screenX, screenY)
                } catch (e: Exception) {
                    // This should NOT happen with proper gating above
                    android.util.Log.e("ARCoreModule", "Hit test failed despite gating: ${e.message}")
                    result.error("HIT_TEST_FAILED", "Hit test failed: ${e.message}", null)
                    return
                }

                var anchor: Anchor? = null
                var hitPose: Pose? = null
                var bestPlane: Plane? = null
                var usedDepthFallback = false

                // STRATEGY 1: Try to find plane-based hits first (most accurate)
                if (hasPlanesAvailable) {
                    for (hit in hits) {
                        val trackable = hit.trackable

                        if (trackable is Plane && trackable.isPoseInPolygon(hit.hitPose)) {
                            // Prefer horizontal planes (ground) over vertical planes (walls)
                            if (bestPlane == null || 
                                (trackable.type == Plane.Type.HORIZONTAL_UPWARD_FACING && 
                                 bestPlane?.type != Plane.Type.HORIZONTAL_UPWARD_FACING)) {
                                
                                anchor?.detach() // Clean up previous attempt
                                anchor = hit.createAnchor()
                                hitPose = hit.hitPose
                                bestPlane = trackable
                                
                                // If we found a ground plane, use it immediately
                                if (trackable.type == Plane.Type.HORIZONTAL_UPWARD_FACING) {
                                    break
                                }
                            }
                        }
                    }
                }

                // STRATEGY 2: Depth-based fallback for shamba (no formal planes needed)
                // This is critical for outdoor environments with uniform textures
                if (anchor == null && hits.isNotEmpty()) {
                    // Use any hit result with valid depth information
                    // InstantPlacement or Depth hits work here
                    for (hit in hits) {
                        val trackable = hit.trackable
                        
                        // Accept InstantPlacementPoint or DepthPoint hits
                        if (trackable is InstantPlacementPoint || 
                            trackable is DepthPoint ||
                            (trackable is Plane && hit.distance > 0)) {
                            
                            anchor = hit.createAnchor()
                            hitPose = hit.hitPose
                            usedDepthFallback = true
                            break
                        }
                    }
                }

                // Only fail if BOTH strategies failed
                if (anchor == null || hitPose == null) {
                    result.error(
                        "NO_GROUND_HIT",
                        "Cannot detect ground. Move camera slowly over textured surfaces (mix of soil, rocks, plants)",
                        null
                    )
                    return
                }

                anchors.add(anchor)

                // Track anchor metadata for aging
                anchorMetadata[anchor] = AnchorMetadata(anchor)

                // Extract position relative to ground reference
                val position = if (groundPlaneSet && groundPlaneAnchor != null) {
                    // Transform to local ground coordinates
                    transformToGroundCoordinates(hitPose)
                } else {
                    // Use world coordinates
                    floatArrayOf(hitPose.tx(), hitPose.ty(), hitPose.tz())
                }

                points.add(position)

                // Calculate real accuracy (method depends on hit type)
                val accuracy = if (usedDepthFallback) {
                    // Depth-based hit: use distance-based accuracy estimation
                    val distance = hitPose.ty() // vertical distance approximation
                    0.05f + (distance * 0.02f) // ~5cm base + 2% of distance
                } else if (bestPlane != null) {
                    // Plane-based hit: use plane confidence
                    val planeExtent = bestPlane.extentX * bestPlane.extentZ
                    calculateRealAccuracy(planeExtent, anchor)
                } else {
                    // Fallback accuracy estimate
                    0.10f // 10cm
                }

                result.success(
                    mapOf(
                        "x" to position[0].toDouble(),
                        "y" to position[1].toDouble(),
                        "z" to position[2].toDouble(),
                        "accuracyLevel" to getAccuracyLevel(accuracy.toDouble()),
                        "horizontalAccuracy" to accuracy.toDouble(),
                        "confidence" to if (usedDepthFallback) {
                            0.7 // Lower confidence for depth-based hits
                        } else if (bestPlane != null) {
                            val planeExtent = bestPlane.extentX * bestPlane.extentZ
                            calculateConfidence(planeExtent, anchor)
                        } else {
                            0.5 // Default confidence
                        },
                        "hitType" to if (usedDepthFallback) "depth" else "plane",
                        "depthAvailable" to isDepthAvailable // DEBUG: Let Flutter know depth status
                    )
                )

                sendEvent(
                    AREventType.ANCHOR_ADDED,
                    mapOf(
                        "anchorId" to anchors.size,
                        "position" to position.toList()
                    )
                )

                // Update baseline distances for drift detection
                updateBaselineDistances()
                
                // Check for drift after adding point
                checkForDrift()

            } catch (e: Exception) {
                result.error("ADD_POINT_ERROR", "Failed to add point: ${e.message}", e.message)
            }
        }
    }

    /**
     * Remove last added point
     */
    private fun removeLastPoint(result: MethodChannel.Result) {
        if (points.isEmpty()) {
            result.success(false)
            return
        }

        points.removeAt(points.size - 1)

        if (anchors.isNotEmpty()) {
            val anchor = anchors.removeAt(anchors.size - 1)
            anchor.detach()
        }

        result.success(true)
    }

    /**
     * Get current tracking state with failure reason details
     * ENHANCED: Now provides specific guidance for outdoor tracking issues
     */
    private fun getTrackingState(result: MethodChannel.Result) {
        val session = arSession
        if (session == null) {
            result.success(mapOf(
                "state" to TrackingState.STOPPED.ordinal,
                "failureReason" to "NONE",
                "message" to "AR session not initialized"
            ))
            return
        }

        try {
            // THREAD SAFETY: Use cached frame if available
            val currentTime = System.currentTimeMillis()
            val frame = if (cachedFrame != null && (currentTime - lastFrameTime) < 100) {
                cachedFrame!!
            } else {
                session.update().also { 
                    cachedFrame = it
                    lastFrameTime = currentTime
                }
            }
            val camera = frame.camera
            val trackingState = camera.trackingState

            // Build detailed tracking response
            val response = mutableMapOf<String, Any>(
                "state" to trackingState.ordinal
            )

            // Add failure reason and user-friendly message for outdoor guidance
            when (trackingState) {
                TrackingState.PAUSED -> {
                    val failureReason = camera.trackingFailureReason
                    response["failureReason"] = failureReason.name
                    
                    // Provide shamba-specific guidance based on failure reason
                    response["message"] = when (failureReason) {
                        TrackingFailureReason.INSUFFICIENT_LIGHT -> 
                            "Too dark - move to brighter area or avoid shadows"
                        
                        TrackingFailureReason.EXCESSIVE_MOTION -> 
                            "Slow down - move camera gently and steadily"
                        
                        TrackingFailureReason.INSUFFICIENT_FEATURES -> 
                            "Point at textured surface (rocks, plants, soil patterns)"
                        
                        TrackingFailureReason.CAMERA_UNAVAILABLE ->
                            "Camera error - close and restart app"
                        
                        TrackingFailureReason.BAD_STATE ->
                            "AR error - restart measurement"
                        
                        else -> "Lost tracking - wave camera slowly over ground"
                    }
                }
                
                TrackingState.TRACKING -> {
                    response["failureReason"] = "NONE"
                    response["message"] = "Tracking stable"
                }
                
                TrackingState.STOPPED -> {
                    response["failureReason"] = "NONE"
                    response["message"] = "AR tracking stopped"
                }
            }

            result.success(response)
        } catch (e: Exception) {
            result.success(mapOf(
                "state" to TrackingState.STOPPED.ordinal,
                "failureReason" to "ERROR",
                "message" to "Error checking tracking: ${e.message}"
            ))
        }
    }

    /**
     * Get plane detection information
     * FIXED: Uses cached frame and sends plane events
     */
    private fun getPlaneDetection(result: MethodChannel.Result) {
        val session = arSession
        if (session == null) {
            result.success(
                mapOf(
                    "planesDetected" to 0,
                    "largestPlaneArea" to 0.0,
                    "isGroundPlaneDetected" to false
                )
            )
            return
        }

        try {
            // THREAD SAFETY: Use cached frame if available
            val currentTime = System.currentTimeMillis()
            val frame = if (cachedFrame != null && (currentTime - lastFrameTime) < 100) {
                cachedFrame!!
            } else {
                session.update().also { 
                    cachedFrame = it
                    lastFrameTime = currentTime
                }
            }
            val planes = frame.getUpdatedTrackables(Plane::class.java)

            var largestArea = 0f
            var hasGroundPlane = false
            var groundPlane: Plane? = null

            for (plane in planes) {
                if (plane.trackingState == TrackingState.TRACKING) {
                    val area = plane.extentX * plane.extentZ
                    if (area > largestArea) {
                        largestArea = area
                    }

                    if (plane.type == Plane.Type.HORIZONTAL_UPWARD_FACING) {
                        hasGroundPlane = true
                        if (groundPlane == null || area > (groundPlane.extentX * groundPlane.extentZ)) {
                            groundPlane = plane
                        }
                    }

                    // Send plane detected event
                    sendEvent(
                        AREventType.PLANE_DETECTED,
                        mapOf(
                            "planeId" to plane.hashCode(),
                            "area" to area.toDouble(),
                            "type" to plane.type.ordinal
                        )
                    )
                }
            }

            result.success(
                mapOf(
                    "planesDetected" to planes.size,
                    "largestPlaneArea" to largestArea.toDouble(),
                    "isGroundPlaneDetected" to hasGroundPlane
                )
            )
        } catch (e: Exception) {
            result.error("PLANE_DETECTION_ERROR", "Failed to get plane info", e.message)
        }
    }

    /**
     * Calibrate AR system
     */
    private fun calibrate(result: MethodChannel.Result) {
        synchronized(arStateLock) {
            // Calibration logic would go here
            // For now, just reset anchors
            anchors.forEach { it.detach() }
            anchors.clear()
            points.clear()
            anchorMetadata.clear()
            baselineDistances.clear()  // Clear drift detection data

            result.success(true)
        }
    }

    /**
     * Set ground reference plane
     * FIXED: Properly establishes coordinate system from ground plane
     */
    private fun setGroundReference(result: MethodChannel.Result) {
        synchronized(arStateLock) {
            val session = arSession
            if (session == null) {
                result.error("NO_SESSION", "AR session not initialized", null)
                return
            }

            try {
                val frame = session.update()
                val planes = frame.getUpdatedTrackables(Plane::class.java)

            // Find largest horizontal ground plane
            var bestPlane: Plane? = null
            var largestArea = 0f

            for (plane in planes) {
                if (plane.trackingState == TrackingState.TRACKING &&
                    plane.type == Plane.Type.HORIZONTAL_UPWARD_FACING) {
                    val area = plane.extentX * plane.extentZ
                    if (area > largestArea) {
                        largestArea = area
                        bestPlane = plane
                    }
                }
            }

            if (bestPlane == null) {
                result.error("NO_GROUND_PLANE", "No ground plane detected", null)
                return
            }

            // Create anchor at plane center
            val anchor = bestPlane.createAnchor(bestPlane.centerPose)
            setGroundReferenceInternal(bestPlane, anchor)

            result.success(
                mapOf(
                    "success" to true,
                    "planeArea" to largestArea.toDouble()
                )
            )
            } catch (e: Exception) {
                result.error("SET_GROUND_ERROR", "Failed to set ground reference", e.message)
            }
        }
    }

    /**
     * Internal: Set ground reference from plane and anchor
     */
    private fun setGroundReferenceInternal(plane: Plane, anchor: Anchor) {
        groundPlaneAnchor?.detach()
        groundPlaneAnchor = anchor
        groundPlaneSet = true

        sendEvent(
            AREventType.GROUND_REFERENCE_SET,
            mapOf(
                "message" to "Ground reference established",
                "area" to (plane.extentX * plane.extentZ).toDouble()
            )
        )
    }

    /**
     * Check if ground reference is set (for UI enforcement)
     */
    private fun isGroundReferenceSet(result: MethodChannel.Result) {
        result.success(groundPlaneSet)
    }

    /**
     * Get comprehensive measurement readiness status
     * Returns all critical flags for Flutter UI state machine
     */
    private fun getMeasurementReadiness(result: MethodChannel.Result) {
        val session = arSession
        if (session == null) {
            result.success(mapOf(
                "ready" to false,
                "reason" to "AR session not initialized"
            ))
            return
        }

        try {
            val currentTime = System.currentTimeMillis()
            val frame = if (cachedFrame != null && (currentTime - lastFrameTime) < 100) {
                cachedFrame!!
            } else {
                session.update().also { 
                    cachedFrame = it
                    lastFrameTime = currentTime
                }
            }
            val camera = frame.camera

            // Check all readiness conditions
            val trackingState = camera.trackingState
            val isTrackingGood = (trackingState == TrackingState.TRACKING)
            
            val stabilityTime = if (trackingStableStart > 0L) {
                currentTime - trackingStableStart
            } else {
                0L
            }
            val isStabilized = (stabilityTime >= requiredStableTime)

            val allPlanes = session.getAllTrackables(Plane::class.java)
            val hasPlanes = allPlanes.any { it.trackingState == TrackingState.TRACKING }

            val canMeasure = isTrackingGood && isStabilized && (hasPlanes || isDepthAvailable)

            result.success(mapOf(
                "ready" to canMeasure,
                "isTracking" to isTrackingGood,
                "isStabilized" to isStabilized,
                "stabilityProgress" to if (isStabilized) 1.0 else (stabilityTime.toDouble() / requiredStableTime.toDouble()),
                "hasPlanes" to hasPlanes,
                "depthAvailable" to isDepthAvailable,
                "groundReferenceSet" to groundPlaneSet,
                "pointCount" to points.size,
                "reason" to when {
                    !isTrackingGood -> "Lost tracking - move camera slowly"
                    !isStabilized -> "Stabilizing... ${((requiredStableTime - stabilityTime) / 1000)}s"
                    !hasPlanes && !isDepthAvailable -> "Scanning ground - point at textured surface"
                    else -> "Ready to measure"
                }
            ))
        } catch (e: Exception) {
            result.success(mapOf(
                "ready" to false,
                "reason" to "Error: ${e.message}"
            ))
        }
    }

    /**
     * Get all collected AR points with their 3D world coordinates
     * Returns list of points for Flutter UI to render lines/area
     */
    private fun getCollectedPoints(result: MethodChannel.Result) {
        synchronized(arStateLock) {
            try {
                val pointsList = mutableListOf<Map<String, Any>>()
                
                anchors.forEachIndexed { index, anchor ->
                    val pose = anchor.pose
                    pointsList.add(mapOf(
                        "index" to index,
                        "x" to pose.tx(),
                        "y" to pose.ty(),
                        "z" to pose.tz(),
                        "timestamp" to (anchorMetadata[anchor]?.creationTime ?: 0L)
                    ))
                }
                
                result.success(mapOf(
                    "points" to pointsList,
                    "count" to anchors.size
                ))
            } catch (e: Exception) {
                result.error("ERROR", "Failed to get points: ${e.message}", null)
            }
        }
    }

    /**
     * Project 3D AR anchors to 2D screen coordinates for Flutter CustomPainter
     * This is the CRITICAL bridge from ARCore's 3D world to Flutter's 2D canvas
     * 
     * Algorithm:
     * 1. Get current camera's view + projection matrices
     * 2. For each anchor, transform 3D world position to clip space
     * 3. Normalize to NDC (Normalized Device Coordinates: -1 to 1)
     * 4. Convert NDC to screen pixels (0,0 = top-left, width,height = bottom-right)
     * 
     * @param arguments Map with "screenWidth" and "screenHeight" from Flutter
     */
    private fun getProjectedPoints(arguments: Any?, result: MethodChannel.Result) {
        synchronized(arStateLock) {
            try {
                val session = arSession
                if (session == null) {
                    result.error("NO_SESSION", "AR session not initialized", null)
                    return
                }

                // Get screen dimensions from Flutter
                val args = arguments as? Map<*, *>
                val screenWidth = (args?.get("screenWidth") as? Number)?.toFloat() ?: 1080f
                val screenHeight = (args?.get("screenHeight") as? Number)?.toFloat() ?: 1920f

                // Use cached frame ONLY - never call session.update() here
                // ARSceneView's render loop already updates frames at 60 FPS
                // Calling session.update() from multiple places causes "Invalid depth" spam
                val currentTime = System.currentTimeMillis()
                val frame = cachedFrame
                if (frame == null || (currentTime - lastFrameTime) > 500) {
                    // Frame too stale or missing - return empty (non-critical)
                    result.success(mapOf(
                        "points" to emptyList<Map<String, Any>>(),
                        "tracking" to false,
                        "message" to "Frame not available"
                    ))
                    return
                }
                
                val camera = frame.camera
                if (camera.trackingState != TrackingState.TRACKING) {
                    result.success(mapOf(
                        "points" to emptyList<Map<String, Any>>(),
                        "tracking" to false
                    ))
                    return
                }

                // Get camera matrices for projection
                val viewMatrix = FloatArray(16)
                val projectionMatrix = FloatArray(16)
                camera.getViewMatrix(viewMatrix, 0)
                camera.getProjectionMatrix(projectionMatrix, 0, 0.1f, 100f)

                // Combined view-projection matrix
                val vpMatrix = FloatArray(16)
                android.opengl.Matrix.multiplyMM(vpMatrix, 0, projectionMatrix, 0, viewMatrix, 0)

                val projectedPoints = mutableListOf<Map<String, Any>>()

                anchors.forEachIndexed { index, anchor ->
                    if (anchor.trackingState == TrackingState.TRACKING) {
                        val pose = anchor.pose
                        
                        // 3D world position
                        val worldPos = floatArrayOf(pose.tx(), pose.ty(), pose.tz(), 1f)
                        
                        // Transform to clip space
                        val clipPos = FloatArray(4)
                        android.opengl.Matrix.multiplyMV(clipPos, 0, vpMatrix, 0, worldPos, 0)
                        
                        // Perspective divide to NDC (-1 to 1)
                        if (clipPos[3] != 0f) {
                            val ndcX = clipPos[0] / clipPos[3]
                            val ndcY = clipPos[1] / clipPos[3]
                            val ndcZ = clipPos[2] / clipPos[3]
                            
                            // Convert NDC to screen pixels
                            // NDC: -1 (left/bottom) to +1 (right/top)
                            // Screen: 0 (left/top) to width/height (right/bottom)
                            val screenX = (ndcX + 1f) * 0.5f * screenWidth
                            val screenY = (1f - ndcY) * 0.5f * screenHeight // Flip Y (NDC bottom=-1, screen top=0)
                            
                            // Calculate distance from camera for depth-based ribbon thickness
                            val cameraPos = camera.pose
                            val dx = pose.tx() - cameraPos.tx()
                            val dy = pose.ty() - cameraPos.ty()
                            val dz = pose.tz() - cameraPos.tz()
                            val distance = kotlin.math.sqrt(dx*dx + dy*dy + dz*dz)
                            
                            // Only include points in front of camera and on screen
                            val isVisible = ndcZ > -1f && ndcZ < 1f && 
                                           screenX >= 0f && screenX <= screenWidth &&
                                           screenY >= 0f && screenY <= screenHeight
                            
                            projectedPoints.add(mapOf(
                                "index" to index,
                                "screenX" to screenX.toDouble(),
                                "screenY" to screenY.toDouble(),
                                "distance" to distance.toDouble(),
                                "visible" to isVisible,
                                "worldX" to pose.tx().toDouble(),
                                "worldY" to pose.ty().toDouble(),
                                "worldZ" to pose.tz().toDouble()
                            ))
                        }
                    }
                }

                result.success(mapOf(
                    "points" to projectedPoints,
                    "tracking" to true,
                    "screenWidth" to screenWidth.toDouble(),
                    "screenHeight" to screenHeight.toDouble()
                ))
            } catch (e: Exception) {
                result.error("ERROR", "Failed to project points: ${e.message}", null)
            }
        }
    }

    /**
     * Get current camera position in screen coordinates (center point for ghost line)
     */
    private fun getCameraPosition(result: MethodChannel.Result) {
        try {
            val session = arSession
            if (session == null) {
                result.error("NO_SESSION", "AR session not initialized", null)
                return
            }

            val currentTime = System.currentTimeMillis()
            val frame = if (cachedFrame != null && (currentTime - lastFrameTime) < 100) {
                cachedFrame!!
            } else {
                session.update().also { 
                    cachedFrame = it
                    lastFrameTime = currentTime
                }
            }

            val camera = frame.camera
            val pose = camera.pose

            result.success(mapOf(
                "x" to pose.tx().toDouble(),
                "y" to pose.ty().toDouble(),
                "z" to pose.tz().toDouble(),
                "tracking" to (camera.trackingState == TrackingState.TRACKING)
            ))
        } catch (e: Exception) {
            result.error("ERROR", "Failed to get camera position: ${e.message}", null)
        }
    }

    /**
     * Dispose AR session
     */
    private fun dispose(result: MethodChannel.Result) {
        synchronized(arStateLock) {
            // ARSceneView handles cleanup automatically
            arSession?.close()
            arSession = null
            anchors.clear()
            points.clear()
            anchorMetadata.clear()
            baselineDistances.clear()
            isTracking = false
            groundPlaneAnchor?.detach()
            groundPlaneAnchor = null
            groundPlaneSet = false
            result.success(null)
        }
    }

    // ============================================================================
    // HELPER METHODS - Critical for accuracy
    // ============================================================================

    /**
     * Check for tracking drift periodically
     * Called by ARSceneView's render loop when needed
     */
    private fun checkDriftIfNeeded() {
        val now = System.currentTimeMillis()
        if (now - lastDriftCheck > driftCheckInterval) {
            synchronized(arStateLock) {
                if (anchors.size >= 2) {
                    checkForDrift()
                }
            }
            lastDriftCheck = now
        }
    }

    /**
     * Update baseline distances between all anchor pairs
     * Called after adding a new anchor
     */
    private fun updateBaselineDistances() {
        if (anchors.size < 2) return
        
        // Record distance between all pairs
        for (i in 0 until anchors.size - 1) {
            for (j in i + 1 until anchors.size) {
                val anchor1 = anchors[i]
                val anchor2 = anchors[j]
                val pair = AnchorPair.of(anchor1, anchor2)  // Use safe constructor
                
                if (!baselineDistances.containsKey(pair)) {
                    val distance = calculateDistance(anchor1.pose, anchor2.pose)
                    baselineDistances[pair] = distance
                }
            }
        }
    }
    
    /**
     * Check for drift in anchor positions
     * Returns true if significant drift detected
     */
    fun checkForDrift(): Boolean {
        val now = System.currentTimeMillis()
        if (now - lastDriftCheck < driftCheckInterval) {
            return false  // Not time to check yet
        }
        
        lastDriftCheck = now
        
        if (anchors.size < 2) return false
        
        var driftDetected = false
        val driftThreshold = 0.05f  // 5cm drift threshold
        
        for ((pair, baselineDistance) in baselineDistances) {
            // Check if anchors still exist
            if (!anchors.contains(pair.a) || !anchors.contains(pair.b)) {
                continue
            }
            
            val currentDistance = calculateDistance(pair.a.pose, pair.b.pose)
            val distanceChange = Math.abs(currentDistance - baselineDistance)
            
            if (distanceChange > driftThreshold) {
                driftDetected = true
                
                // Send drift warning
                sendEvent(
                    AREventType.DRIFT_DETECTED,
                    mapOf(
                        "distanceChange" to distanceChange.toDouble(),
                        "baselineDistance" to baselineDistance.toDouble(),
                        "currentDistance" to currentDistance.toDouble(),
                        "threshold" to driftThreshold.toDouble()
                    )
                )
                break
            }
        }
        
        return driftDetected
    }
    
    /**
     * Calculate Euclidean distance between two poses
     */
    private fun calculateDistance(pose1: Pose, pose2: Pose): Float {
        val dx = pose1.tx() - pose2.tx()
        val dy = pose1.ty() - pose2.ty()
        val dz = pose1.tz() - pose2.tz()
        return Math.sqrt((dx * dx + dy * dy + dz * dz).toDouble()).toFloat()
    }

    /**
     * Transform world coordinates to local ground coordinates
     */
    private fun transformToGroundCoordinates(worldPose: Pose): FloatArray {
        val groundAnchor = groundPlaneAnchor
        if (groundAnchor == null || !groundPlaneSet) {
            // No ground reference, use world coordinates
            return floatArrayOf(worldPose.tx(), worldPose.ty(), worldPose.tz())
        }

        // Get inverse of ground anchor pose
        val groundPose = groundAnchor.pose
        val inverseGroundPose = groundPose.inverse()

        // Transform world pose to local coordinates
        val localPose = inverseGroundPose.compose(worldPose)

        return floatArrayOf(
            localPose.tx(),
            localPose.ty(), // Should be close to 0 for ground points
            localPose.tz()
        )
    }

    /**
     * Calculate real accuracy from plane extent and anchor age
     */
    private fun calculateRealAccuracy(planeExtent: Float, anchor: Anchor): Double {
        // Larger planes = better accuracy
        val planeConfidence = when {
            planeExtent > 2.0f -> 0.3  // Excellent (30cm)
            planeExtent > 1.0f -> 0.5  // Good (50cm)
            planeExtent > 0.5f -> 1.0  // Fair (1m)
            else -> 2.0                // Poor (2m)
        }

        // Factor in anchor age - newer anchors are noisier
        val metadata = anchorMetadata[anchor]
        val agePenalty = if (metadata != null) {
            val ageSeconds = (System.currentTimeMillis() - metadata.creationTime) / 1000.0
            when {
                ageSeconds < 2.0 -> 1.5   // Very young, noisy
                ageSeconds < 5.0 -> 1.2   // Still settling
                ageSeconds < 10.0 -> 1.0  // Good stability
                else -> 0.9               // Excellent stability
            }
        } else {
            1.2  // Unknown age, conservative estimate
        }

        return planeConfidence * agePenalty
    }

    /**
     * Calculate confidence score from plane extent and anchor stability
     */
    private fun calculateConfidence(planeExtent: Float, anchor: Anchor? = null): Double {
        val planeScore = when {
            planeExtent > 2.0f -> 0.95
            planeExtent > 1.0f -> 0.85
            planeExtent > 0.5f -> 0.75
            else -> 0.60
        }
        
        // Factor in anchor stability
        val stabilityScore = if (anchor != null) {
            val metadata = anchorMetadata[anchor]
            if (metadata != null) {
                val ageSeconds = (System.currentTimeMillis() - metadata.creationTime) / 1000.0
                when {
                    ageSeconds < 2.0 -> 0.70   // Low confidence, still settling
                    ageSeconds < 5.0 -> 0.85   // Medium confidence
                    ageSeconds < 10.0 -> 0.95  // High confidence
                    else -> 1.0                // Maximum confidence
                }
            } else {
                0.80  // Unknown, moderate confidence
            }
        } else {
            1.0  // No anchor, use plane score only
        }
        
        return planeScore * stabilityScore
    }

    /**
     * Send event to Flutter
     */
    private fun sendEvent(type: AREventType, data: Map<String, Any>?) {
        eventSink?.success(
            mapOf(
                "type" to type.ordinal,
                "data" to data
            )
        )
    }

    /**
     * Get accuracy level from horizontal accuracy
     */
    private fun getAccuracyLevel(horizontalAccuracy: Double): Int {
        return when {
            horizontalAccuracy < 3.0 -> 0 // Good
            horizontalAccuracy < 8.0 -> 1 // Fair
            else -> 2 // Poor
        }
    }

    enum class AREventType {
        TRACKING_STATE_CHANGED,
        PLANE_DETECTED,
        PLANE_UPDATED,
        ANCHOR_ADDED,
        ACCURACY_CHANGED,
        DRIFT_DETECTED,
        GROUND_REFERENCE_SET,
        ERROR
    }
}
