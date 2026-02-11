#include "measurement_engine.h"
#include <algorithm>
#include <cstring>

namespace shamba {

MeasurementEngine::MeasurementEngine()
    : trackingState_(TrackingState::STOPPED)
    , trackingStableTime_(0.0f)
    , groundY_(0.0f)
    , hasGroundReference_(false) {
}

MeasurementEngine::~MeasurementEngine() {
}

// === TRACKING STATE CONTROL ===

void MeasurementEngine::setTrackingState(TrackingState state) {
    // Reset stability timer if state changed
    if (state != trackingState_) {
        if (state == TrackingState::TRACKING) {
            // Just entered TRACKING state - start stability timer
            trackingStableTime_ = 0.0f;
        } else {
            // Lost tracking - reset timer
            trackingStableTime_ = 0.0f;
        }
        trackingState_ = state;
    }
}

bool MeasurementEngine::isTrackingStable() const {
    return trackingState_ == TrackingState::TRACKING && 
           trackingStableTime_ >= REQUIRED_STABLE_TIME;
}

void MeasurementEngine::updateTrackingStability(float deltaTime) {
    if (trackingState_ == TrackingState::TRACKING) {
        trackingStableTime_ += deltaTime;
    } else {
        trackingStableTime_ = 0.0f;
    }
}

// === RAY CREATION ===

Ray MeasurementEngine::createRay(
    const float* cameraPose,
    const float* cameraIntrinsics,
    float screenX,
    float screenY,
    float screenWidth,
    float screenHeight
) {
    // Extract camera position
    Vec3 origin(cameraPose[0], cameraPose[1], cameraPose[2]);
    
    // Extract camera rotation (quaternion)
    float qx = cameraPose[3];
    float qy = cameraPose[4];
    float qz = cameraPose[5];
    float qw = cameraPose[6];
    
    // Extract intrinsics
    float fx = cameraIntrinsics[0];
    float fy = cameraIntrinsics[1];
    float cx = cameraIntrinsics[2];
    float cy = cameraIntrinsics[3];
    
    // Convert screen coords to normalized device coords
    float ndcX = (screenX - cx) / fx;
    float ndcY = (screenY - cy) / fy;
    
    // Ray direction in camera space (OpenGL convention: -Z forward)
    Vec3 rayDir(ndcX, -ndcY, -1.0f);
    
    // Rotate ray direction by camera quaternion to get world space direction
    // Quaternion rotation: v' = q * v * q^-1
    // For unit quaternion q, q^-1 = q* (conjugate)
    
    // Convert to rotation matrix (more efficient for single vector)
    float xx = qx * qx;
    float yy = qy * qy;
    float zz = qz * qz;
    float xy = qx * qy;
    float xz = qx * qz;
    float yz = qy * qz;
    float wx = qw * qx;
    float wy = qw * qy;
    float wz = qw * qz;
    
    // Rotation matrix (column-major)
    float m00 = 1 - 2 * (yy + zz);
    float m01 = 2 * (xy - wz);
    float m02 = 2 * (xz + wy);
    
    float m10 = 2 * (xy + wz);
    float m11 = 1 - 2 * (xx + zz);
    float m12 = 2 * (yz - wx);
    
    float m20 = 2 * (xz - wy);
    float m21 = 2 * (yz + wx);
    float m22 = 1 - 2 * (xx + yy);
    
    // Transform ray direction to world space
    Vec3 worldDir(
        m00 * rayDir.x + m01 * rayDir.y + m02 * rayDir.z,
        m10 * rayDir.x + m11 * rayDir.y + m12 * rayDir.z,
        m20 * rayDir.x + m21 * rayDir.y + m22 * rayDir.z
    );
    
    return Ray(origin, worldDir);
}

// === GROUND-PLANE INTERSECTION ===

bool MeasurementEngine::intersectGroundPlane(
    const Ray& ray,
    float groundY,
    Vec3& outPoint
) {
    // Ray equation: P = O + t*D
    // Plane equation: y = groundY
    // Intersection: O.y + t*D.y = groundY
    // Solve for t: t = (groundY - O.y) / D.y
    
    // Check if ray is pointing downward (or at least not upward)
    if (ray.direction.y >= 0.0f) {
        // Ray pointing up or parallel to ground - no intersection
        return false;
    }
    
    // Calculate intersection parameter t
    float t = (groundY - ray.origin.y) / ray.direction.y;
    
    // t must be positive (intersection in front of camera)
    if (t < 0.0f) {
        return false;
    }
    
    // Calculate intersection point
    outPoint = ray.origin + ray.direction * t;
    
    // Sanity check: intersection should be within reasonable distance
    // (e.g., within 100 meters of camera)
    float distance = t * ray.direction.length();
    if (distance > 100.0f) {
        return false;
    }
    
    return true;
}

bool MeasurementEngine::hitTestGround(
    const float* cameraPose,
    const float* cameraIntrinsics,
    float screenX,
    float screenY,
    float screenWidth,
    float screenHeight,
    Vec3& outPoint
) {
    // CRITICAL: Guard against invalid view size (fixes "Invalid ray produced by view data!")
    if (screenWidth <= 0.0f || screenHeight <= 0.0f) {
        // This happens when ARCore starts before SurfaceView is ready
        return false;
    }
    
    // Create ray from camera
    Ray ray = createRay(
        cameraPose,
        cameraIntrinsics,
        screenX,
        screenY,
        screenWidth,
        screenHeight
    );
    
    // Use ground reference if set, otherwise use y=0
    float groundY = hasGroundReference_ ? groundY_ : 0.0f;
    
    // Intersect with ground plane
    return intersectGroundPlane(ray, groundY, outPoint);
}

// === GROUND REFERENCE ===

void MeasurementEngine::setGroundReference(const Vec3& point) {
    groundY_ = point.y;
    hasGroundReference_ = true;
}

// === MEASUREMENT POINTS ===

void MeasurementEngine::addPoint(const Vec3& point) {
    points_.push_back(point);
}

void MeasurementEngine::removeLastPoint() {
    if (!points_.empty()) {
        points_.pop_back();
    }
}

void MeasurementEngine::clearPoints() {
    points_.clear();
}

// === AREA & PERIMETER ===

float MeasurementEngine::calculateArea() const {
    if (points_.size() < 3) {
        return 0.0f;
    }
    
    // Use shoelace formula (polygon area in 2D projection)
    // Project to XZ plane (horizontal ground plane)
    float area = 0.0f;
    
    for (size_t i = 0; i < points_.size(); i++) {
        const Vec3& p1 = points_[i];
        const Vec3& p2 = points_[(i + 1) % points_.size()];
        
        // Shoelace formula: area = 0.5 * |sum((x_i * z_{i+1}) - (x_{i+1} * z_i))|
        area += (p1.x * p2.z) - (p2.x * p1.z);
    }
    
    return std::abs(area) * 0.5f;
}

float MeasurementEngine::calculatePerimeter() const {
    if (points_.size() < 2) {
        return 0.0f;
    }
    
    float perimeter = 0.0f;
    
    for (size_t i = 0; i < points_.size(); i++) {
        const Vec3& p1 = points_[i];
        const Vec3& p2 = points_[(i + 1) % points_.size()];
        
        perimeter += distance(p1, p2);
    }
    
    return perimeter;
}

} // namespace shamba
