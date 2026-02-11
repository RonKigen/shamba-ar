#include <jni.h>
#include <android/log.h>
#include <string>
#include "measurement_engine.h"

#define LOG_TAG "ShambaAR_Native"
#define LOGI(...) __android_log_print(ANDROID_LOG_INFO, LOG_TAG, __VA_ARGS__)
#define LOGE(...) __android_log_print(ANDROID_LOG_ERROR, LOG_TAG, __VA_ARGS__)

using namespace shamba;

// Global engine instance (one per app lifecycle)
static MeasurementEngine* g_engine = nullptr;

// Global JavaVM pointer for JNI threading
static JavaVM* g_javaVM = nullptr;

// === JNI Helper Functions ===

/**
 * Get JNIEnv for current thread with proper attach/detach
 * CRITICAL: Fixes "Attempt to get JNIEnv* on thread not attached to JVM"
 */
class JNIEnvGuard {
public:
    JNIEnvGuard() : env_(nullptr), didAttach_(false) {
        if (g_javaVM == nullptr) {
            LOGE("JavaVM not initialized");
            return;
        }
        
        // Try to get existing JNIEnv
        if (g_javaVM->GetEnv((void**)&env_, JNI_VERSION_1_6) != JNI_OK) {
            // Not attached - attach now
            if (g_javaVM->AttachCurrentThread(&env_, nullptr) == JNI_OK) {
                didAttach_ = true;
            } else {
                LOGE("Failed to attach thread to JVM");
                env_ = nullptr;
            }
        }
    }
    
    ~JNIEnvGuard() {
        // Detach ONLY if we attached
        if (didAttach_ && g_javaVM != nullptr) {
            g_javaVM->DetachCurrentThread();
        }
    }
    
    JNIEnv* get() { return env_; }
    bool isValid() { return env_ != nullptr; }
    
private:
    JNIEnv* env_;
    bool didAttach_;
};

// Convert Java float array to C++ float pointer
static bool getFloatArray(JNIEnv* env, jfloatArray jArray, float* outArray, int expectedSize) {
    if (jArray == nullptr) {
        LOGE("Float array is null");
        return false;
    }
    
    jsize len = env->GetArrayLength(jArray);
    if (len != expectedSize) {
        LOGE("Float array length mismatch: expected %d, got %d", expectedSize, len);
        return false;
    }
    
    env->GetFloatArrayRegion(jArray, 0, len, outArray);
    return true;
}

// === JNI Lifecycle Functions ===

extern "C" JNIEXPORT jlong JNICALL
Java_com_shamba_ar_MeasurementEngineJNI_nativeCreate(
    JNIEnv* env,
    jobject /* this */
) {
    LOGI("Creating native measurement engine");
    
    // Store JavaVM for multi-threaded JNI calls
    if (g_javaVM == nullptr) {
        env->GetJavaVM(&g_javaVM);
    }
    
    MeasurementEngine* engine = new MeasurementEngine();
    g_engine = engine; // Store global reference
    return reinterpret_cast<jlong>(engine);
}

extern "C" JNIEXPORT void JNICALL
Java_com_shamba_ar_MeasurementEngineJNI_nativeDestroy(
    JNIEnv* env,
    jobject /* this */,
    jlong handle
) {
    LOGI("Destroying native measurement engine");
    MeasurementEngine* engine = reinterpret_cast<MeasurementEngine*>(handle);
    if (engine == g_engine) {
        g_engine = nullptr;
    }
    delete engine;
}

// === JNI Tracking State Functions ===

extern "C" JNIEXPORT void JNICALL
Java_com_shamba_ar_MeasurementEngineJNI_setTrackingState(
    JNIEnv* env,
    jobject /* this */,
    jlong handle,
    jint state
) {
    MeasurementEngine* engine = reinterpret_cast<MeasurementEngine*>(handle);
    if (!engine) {
        LOGE("Invalid engine handle");
        return;
    }
    
    engine->setTrackingState(static_cast<TrackingState>(state));
}

extern "C" JNIEXPORT jboolean JNICALL
Java_com_shamba_ar_MeasurementEngineJNI_isTrackingStable(
    JNIEnv* env,
    jobject /* this */,
    jlong handle
) {
    MeasurementEngine* engine = reinterpret_cast<MeasurementEngine*>(handle);
    if (!engine) {
        LOGE("Invalid engine handle");
        return JNI_FALSE;
    }
    
    return engine->isTrackingStable() ? JNI_TRUE : JNI_FALSE;
}

extern "C" JNIEXPORT void JNICALL
Java_com_shamba_ar_MeasurementEngineJNI_updateTrackingStability(
    JNIEnv* env,
    jobject /* this */,
    jlong handle,
    jfloat deltaTime
) {
    MeasurementEngine* engine = reinterpret_cast<MeasurementEngine*>(handle);
    if (!engine) {
        LOGE("Invalid engine handle");
        return;
    }
    
    engine->updateTrackingStability(deltaTime);
}

// === JNI Hit Test Functions ===

extern "C" JNIEXPORT jfloatArray JNICALL
Java_com_shamba_ar_MeasurementEngineJNI_hitTestGround(
    JNIEnv* env,
    jobject /* this */,
    jlong handle,
    jfloatArray cameraPose,
    jfloatArray cameraIntrinsics,
    jfloat screenX,
    jfloat screenY,
    jfloat screenWidth,
    jfloat screenHeight
) {
    MeasurementEngine* engine = reinterpret_cast<MeasurementEngine*>(handle);
    if (!engine) {
        LOGE("Invalid engine handle");
        return nullptr;
    }
    
    // Extract camera pose (7 floats: tx, ty, tz, qx, qy, qz, qw)
    float pose[7];
    if (!getFloatArray(env, cameraPose, pose, 7)) {
        return nullptr;
    }
    
    // Extract camera intrinsics (4 floats: fx, fy, cx, cy)
    float intrinsics[4];
    if (!getFloatArray(env, cameraIntrinsics, intrinsics, 4)) {
        return nullptr;
    }
    
    // Perform hit test
    Vec3 hitPoint;
    bool hit = engine->hitTestGround(
        pose,
        intrinsics,
        screenX,
        screenY,
        screenWidth,
        screenHeight,
        hitPoint
    );
    
    if (!hit) {
        LOGI("Ground hit test failed (ray parallel or pointing up)");
        return nullptr;
    }
    
    // Return hit point as float array [x, y, z]
    jfloatArray result = env->NewFloatArray(3);
    float point[3] = { hitPoint.x, hitPoint.y, hitPoint.z };
    env->SetFloatArrayRegion(result, 0, 3, point);
    
    LOGI("Ground hit test success: (%.2f, %.2f, %.2f)", hitPoint.x, hitPoint.y, hitPoint.z);
    return result;
}

// === JNI Ground Reference Functions ===

extern "C" JNIEXPORT void JNICALL
Java_com_shamba_ar_MeasurementEngineJNI_setGroundReference(
    JNIEnv* env,
    jobject /* this */,
    jlong handle,
    jfloatArray point
) {
    MeasurementEngine* engine = reinterpret_cast<MeasurementEngine*>(handle);
    if (!engine) {
        LOGE("Invalid engine handle");
        return;
    }
    
    float p[3];
    if (!getFloatArray(env, point, p, 3)) {
        return;
    }
    
    Vec3 groundPoint(p[0], p[1], p[2]);
    engine->setGroundReference(groundPoint);
    
    LOGI("Ground reference set to y=%.2f", p[1]);
}

extern "C" JNIEXPORT jboolean JNICALL
Java_com_shamba_ar_MeasurementEngineJNI_hasGroundReference(
    JNIEnv* env,
    jobject /* this */,
    jlong handle
) {
    MeasurementEngine* engine = reinterpret_cast<MeasurementEngine*>(handle);
    if (!engine) {
        LOGE("Invalid engine handle");
        return JNI_FALSE;
    }
    
    return engine->hasGroundReference() ? JNI_TRUE : JNI_FALSE;
}

// === JNI Measurement Functions ===

extern "C" JNIEXPORT void JNICALL
Java_com_shamba_ar_MeasurementEngineJNI_addPoint(
    JNIEnv* env,
    jobject /* this */,
    jlong handle,
    jfloatArray point
) {
    MeasurementEngine* engine = reinterpret_cast<MeasurementEngine*>(handle);
    if (!engine) {
        LOGE("Invalid engine handle");
        return;
    }
    
    float p[3];
    if (!getFloatArray(env, point, p, 3)) {
        return;
    }
    
    Vec3 measurementPoint(p[0], p[1], p[2]);
    engine->addPoint(measurementPoint);
    
    LOGI("Point added: (%.2f, %.2f, %.2f) [Total: %d points]", 
         p[0], p[1], p[2], engine->getPointCount());
}

extern "C" JNIEXPORT void JNICALL
Java_com_shamba_ar_MeasurementEngineJNI_removeLastPoint(
    JNIEnv* env,
    jobject /* this */,
    jlong handle
) {
    MeasurementEngine* engine = reinterpret_cast<MeasurementEngine*>(handle);
    if (!engine) {
        LOGE("Invalid engine handle");
        return;
    }
    
    engine->removeLastPoint();
    LOGI("Last point removed [Remaining: %d points]", engine->getPointCount());
}

extern "C" JNIEXPORT void JNICALL
Java_com_shamba_ar_MeasurementEngineJNI_clearPoints(
    JNIEnv* env,
    jobject /* this */,
    jlong handle
) {
    MeasurementEngine* engine = reinterpret_cast<MeasurementEngine*>(handle);
    if (!engine) {
        LOGE("Invalid engine handle");
        return;
    }
    
    engine->clearPoints();
    LOGI("All points cleared");
}

extern "C" JNIEXPORT jint JNICALL
Java_com_shamba_ar_MeasurementEngineJNI_getPointCount(
    JNIEnv* env,
    jobject /* this */,
    jlong handle
) {
    MeasurementEngine* engine = reinterpret_cast<MeasurementEngine*>(handle);
    if (!engine) {
        LOGE("Invalid engine handle");
        return 0;
    }
    
    return engine->getPointCount();
}

extern "C" JNIEXPORT jfloat JNICALL
Java_com_shamba_ar_MeasurementEngineJNI_calculateArea(
    JNIEnv* env,
    jobject /* this */,
    jlong handle
) {
    MeasurementEngine* engine = reinterpret_cast<MeasurementEngine*>(handle);
    if (!engine) {
        LOGE("Invalid engine handle");
        return 0.0f;
    }
    
    float area = engine->calculateArea();
    LOGI("Area calculated: %.2f m²", area);
    return area;
}

extern "C" JNIEXPORT jfloat JNICALL
Java_com_shamba_ar_MeasurementEngineJNI_calculatePerimeter(
    JNIEnv* env,
    jobject /* this */,
    jlong handle
) {
    MeasurementEngine* engine = reinterpret_cast<MeasurementEngine*>(handle);
    if (!engine) {
        LOGE("Invalid engine handle");
        return 0.0f;
    }
    
    float perimeter = engine->calculatePerimeter();
    LOGI("Perimeter calculated: %.2f m", perimeter);
    return perimeter;
}
