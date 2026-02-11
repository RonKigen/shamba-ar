package com.shamba.ar

import android.content.Context
import android.view.View
import com.google.ar.core.Config
import com.google.ar.core.Session
import com.google.ar.sceneform.ArSceneView
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

/**
 * Factory for creating ARCore camera views
 * Integrates ARCore's SceneView with Flutter's platform view system
 */
class ARCoreViewFactory(
    private val sessionProvider: () -> Session?
) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {

    override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
        return ARCorePlatformView(context, sessionProvider)
    }
}

/**
 * Safe ArSceneView that handles SessionPausedException during navigation
 * Prevents crash when Choreographer callback fires after session is paused
 */
class SafeArSceneView(context: Context) : ArSceneView(context) {
    private var isPaused = false
    private var isDetached = false
    
    override fun onBeginFrame(time: Long): Boolean {
        // Don't even try to render if we're paused or detached
        if (isPaused || isDetached) {
            return false
        }
        
        return try {
            super.onBeginFrame(time)
        } catch (e: com.google.ar.core.exceptions.SessionPausedException) {
            // Session was paused during navigation - mark as paused to stop frame callbacks
            android.util.Log.d("SafeArSceneView", "Session paused, stopping frame callbacks")
            isPaused = true
            false
        } catch (e: Exception) {
            android.util.Log.e("SafeArSceneView", "Error in frame update: ${e.message}")
            false
        }
    }
    
    override fun pause() {
        isPaused = true
        try {
            super.pause()
        } catch (e: Exception) {
            android.util.Log.e("SafeArSceneView", "Error pausing: ${e.message}")
        }
    }
    
    override fun resume() {
        isPaused = false
        isDetached = false
        try {
            super.resume()
        } catch (e: Exception) {
            android.util.Log.e("SafeArSceneView", "Error resuming: ${e.message}")
        }
    }
    
    override fun onDetachedFromWindow() {
        isDetached = true
        isPaused = true
        try {
            super.onDetachedFromWindow()
        } catch (e: Exception) {
            android.util.Log.e("SafeArSceneView", "Error detaching: ${e.message}")
        }
    }
}

/**
 * Platform view that displays ARCore camera feed
 */
class ARCorePlatformView(
    private val context: Context,
    private val sessionProvider: () -> Session?
) : PlatformView {

    private val arSceneView: SafeArSceneView = SafeArSceneView(context)

    init {
        try {
            // Configure ARSceneView for proper portrait orientation
            arSceneView.scene.camera.nearClipPlane = 0.1f
            arSceneView.scene.camera.farClipPlane = 100f
            
            // Get session when needed
            val session = sessionProvider()
            
            if (session == null) {
                android.util.Log.e("ARCorePlatformView", "❌ Session is null! AR view will be black")
            } else {
                android.util.Log.d("ARCorePlatformView", "✅ Got AR session, setting up view")
                
                // CRITICAL: Resume session if it was paused
                try {
                    session.resume()
                    android.util.Log.d("ARCorePlatformView", "✅ Session resumed")
                } catch (e: Exception) {
                    android.util.Log.w("ARCorePlatformView", "Session already resumed or error: ${e.message}")
                }
            }
            
            // Setup session with ArSceneView (this handles texture automatically)
            arSceneView.setupSession(session)
            
            // Enable plane detection and rendering
            arSceneView.planeRenderer.isEnabled = true
            arSceneView.planeRenderer.isVisible = true
            
            // Start rendering - ArSceneView handles session.update() automatically
            arSceneView.resume()
            
            android.util.Log.d("ARCorePlatformView", "✅ ARSceneView fully initialized and rendering")
        } catch (e: Exception) {
            android.util.Log.e("ARCorePlatformView", "❌ Failed to setup AR scene: ${e.message}", e)
        }
    }

    override fun getView(): View {
        return arSceneView
    }

    override fun dispose() {
        try {
            arSceneView.pause()
            arSceneView.destroy()
        } catch (e: Exception) {
            android.util.Log.e("ARCorePlatformView", "Error disposing view: ${e.message}")
        }
    }
}
