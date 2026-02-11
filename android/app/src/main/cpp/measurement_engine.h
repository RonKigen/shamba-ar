#ifndef MEASUREMENT_ENGINE_H
#define MEASUREMENT_ENGINE_H

#include <vector>
#include <cmath>

namespace shamba {

// 3D Vector structure
struct Vec3 {
    float x, y, z;
    
    Vec3() : x(0), y(0), z(0) {}
    Vec3(float x_, float y_, float z_) : x(x_), y(y_), z(z_) {}
    
    Vec3 operator+(const Vec3& other) const {
        return Vec3(x + other.x, y + other.y, z + other.z);
    }
    
    Vec3 operator-(const Vec3& other) const {
        return Vec3(x - other.x, y - other.y, z - other.z);
    }
    
    Vec3 operator*(float scalar) const {
        return Vec3(x * scalar, y * scalar, z * scalar);
    }
    
    float dot(const Vec3& other) const {
        return x * other.x + y * other.y + z * other.z;
    }
    
    float length() const {
        return std::sqrt(x * x + y * y + z * z);
    }
    
    Vec3 normalized() const {
        float len = length();
        return (len > 0) ? Vec3(x / len, y / len, z / len) : Vec3();
    }
};

// Ray structure for hit testing
struct Ray {
    Vec3 origin;
    Vec3 direction;
    
    Ray() {}
    Ray(const Vec3& o, const Vec3& d) : origin(o), direction(d.normalized()) {}
};

// Tracking state enum (matches ARCore)
enum class TrackingState {
    STOPPED = 0,
    PAUSED = 1,
    TRACKING = 2
};

/**
 * Core Measurement Engine
 * 
 * This is the heart of ShambaAR's accuracy.
 * Implements ground-plane ray intersection for outdoor land measurement.
 * Replaces depth-based hit testing which fails outdoors.
 */
class MeasurementEngine {
public:
    MeasurementEngine();
    ~MeasurementEngine();
    
    // === TRACKING STATE CONTROL ===
    
    /**
     * Set current tracking state (from ARCore)
     */
    void setTrackingState(TrackingState state);
    
    /**
     * Get current tracking state
     */
    TrackingState getTrackingState() const { return trackingState_; }
    
    /**
     * Check if tracking is stable (2+ seconds of TRACKING state)
     */
    bool isTrackingStable() const;
    
    /**
     * Update tracking stability timer (call every frame)
     */
    void updateTrackingStability(float deltaTime);
    
    // === RAY-GROUND INTERSECTION ===
    
    /**
     * Create a ray from camera pose and screen coordinates
     * 
     * @param cameraPose Camera pose (7 floats: tx, ty, tz, qx, qy, qz, qw)
     * @param cameraIntrinsics Camera intrinsics (4 floats: fx, fy, cx, cy)
     * @param screenX Screen X coordinate (pixels)
     * @param screenY Screen Y coordinate (pixels)
     * @param screenWidth Screen width (pixels)
     * @param screenHeight Screen height (pixels)
     */
    Ray createRay(
        const float* cameraPose,
        const float* cameraIntrinsics,
        float screenX,
        float screenY,
        float screenWidth,
        float screenHeight
    );
    
    /**
     * Intersect ray with ground plane
     * 
     * @param ray The ray to intersect
     * @param groundY Ground plane Y coordinate (height)
     * @param outPoint Output intersection point
     * @return true if intersection found, false if ray parallel or pointing up
     */
    bool intersectGroundPlane(
        const Ray& ray,
        float groundY,
        Vec3& outPoint
    );
    
    /**
     * Smart ground-plane hit test (combines ray creation and intersection)
     * 
     * @param cameraPose Camera pose (7 floats)
     * @param cameraIntrinsics Camera intrinsics (4 floats)
     * @param screenX Screen X coordinate
     * @param screenY Screen Y coordinate
     * @param screenWidth Screen width
     * @param screenHeight Screen height
     * @param outPoint Output intersection point
     * @return true if hit found
     */
    bool hitTestGround(
        const float* cameraPose,
        const float* cameraIntrinsics,
        float screenX,
        float screenY,
        float screenWidth,
        float screenHeight,
        Vec3& outPoint
    );
    
    // === GROUND REFERENCE ===
    
    /**
     * Set ground reference plane from first anchor
     */
    void setGroundReference(const Vec3& point);
    
    /**
     * Get ground plane Y coordinate
     */
    float getGroundY() const { return groundY_; }
    
    /**
     * Check if ground reference is set
     */
    bool hasGroundReference() const { return hasGroundReference_; }
    
    // === MEASUREMENT POINTS ===
    
    /**
     * Add measurement point
     */
    void addPoint(const Vec3& point);
    
    /**
     * Remove last point
     */
    void removeLastPoint();
    
    /**
     * Clear all points
     */
    void clearPoints();
    
    /**
     * Get all points
     */
    const std::vector<Vec3>& getPoints() const { return points_; }
    
    /**
     * Get point count
     */
    int getPointCount() const { return points_.size(); }
    
    // === AREA & PERIMETER ===
    
    /**
     * Calculate area of polygon formed by points (square meters)
     */
    float calculateArea() const;
    
    /**
     * Calculate perimeter of polygon (meters)
     */
    float calculatePerimeter() const;
    
    /**
     * Convert area to hectares
     */
    static float toHectares(float squareMeters) {
        return squareMeters / 10000.0f;
    }
    
    /**
     * Convert area to acres
     */
    static float toAcres(float squareMeters) {
        return squareMeters / 4046.86f;
    }
    
private:
    // Tracking state
    TrackingState trackingState_;
    float trackingStableTime_;
    static constexpr float REQUIRED_STABLE_TIME = 2.0f; // 2 seconds
    
    // Ground reference
    float groundY_;
    bool hasGroundReference_;
    
    // Measurement points
    std::vector<Vec3> points_;
    
    // Helper: Calculate distance between two points
    float distance(const Vec3& a, const Vec3& b) const {
        return (b - a).length();
    }
};

} // namespace shamba

#endif // MEASUREMENT_ENGINE_H
