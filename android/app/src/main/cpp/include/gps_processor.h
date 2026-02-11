#ifndef SHAMBA_GPS_PROCESSOR_H
#define SHAMBA_GPS_PROCESSOR_H

#include <vector>
#include <cmath>
#include <chrono>

namespace shamba {

/**
 * GPS-AR Fusion Processor with Kalman Filter
 * 
 * Fuses GPS coordinates with ARCore local coordinates for accurate
 * land boundary mapping in outdoor environments.
 * 
 * Key Features:
 * - Extended Kalman Filter for GPS noise reduction
 * - GPS-AR coordinate transformation
 * - Accuracy estimation based on GPS HDOP
 * - Temporal smoothing for walking speed
 */
class GPSProcessor {
public:
    struct GPSPoint {
        double latitude;
        double longitude;
        double altitude;
        float accuracy;  // Horizontal accuracy in meters
        long timestamp;  // Unix timestamp in milliseconds
    };

    struct ARPoint {
        float x;  // Local AR coordinate
        float y;  // Elevation
        float z;  // Local AR coordinate
        long timestamp;
    };

    struct FusedPoint {
        double latitude;
        double longitude;
        double altitude;
        float x_local;  // AR local coordinates
        float z_local;
        float accuracy;
        float confidence;  // 0.0-1.0 fusion confidence
    };

    GPSProcessor();
    ~GPSProcessor() = default;

    /**
     * Initialize GPS-AR fusion with ground zero anchor
     * @param gps Ground zero GPS coordinates
     * @param ar Ground zero AR local coordinates
     */
    void setGroundZero(const GPSPoint& gps, const ARPoint& ar);

    /**
     * Process new GPS reading with Kalman filter
     * @param gps Raw GPS reading
     * @return Filtered GPS coordinates
     */
    GPSPoint processGPS(const GPSPoint& gps);

    /**
     * Fuse GPS and AR coordinates
     * @param gps Current GPS reading
     * @param ar Current AR local coordinates
     * @return Fused coordinates with accuracy estimate
     */
    FusedPoint fuseCoordinates(const GPSPoint& gps, const ARPoint& ar);

    /**
     * Transform AR local coordinates to GPS lat/lon
     * @param x AR local X coordinate
     * @param z AR local Z coordinate
     * @return Estimated GPS coordinates
     */
    GPSPoint arToGPS(float x, float z);

    /**
     * Calculate distance between two GPS points (Haversine formula)
     * @param p1 First point
     * @param p2 Second point
     * @return Distance in meters
     */
    static double calculateDistance(const GPSPoint& p1, const GPSPoint& p2);

    /**
     * Check if GPS accuracy is acceptable for land measurement
     * @param accuracy GPS horizontal accuracy in meters
     * @return true if acceptable (< 5m for rural land)
     */
    static bool isAccuracyAcceptable(float accuracy);

    /**
     * Reset Kalman filter (called when GPS jumps or user moves too fast)
     */
    void resetFilter();

private:
    // Kalman filter state
    struct KalmanState {
        double lat;
        double lon;
        double lat_velocity;
        double lon_velocity;
        double lat_variance;
        double lon_variance;
        long last_update;
    } kalman_state_;

    // Ground zero reference
    GPSPoint ground_zero_gps_;
    ARPoint ground_zero_ar_;
    bool ground_zero_set_ = false;

    // GPS-AR transformation parameters
    double meters_per_degree_lat_;
    double meters_per_degree_lon_;
    double heading_offset_;  // Rotation between GPS north and AR Z-axis

    /**
     * Kalman filter prediction step
     */
    void kalmanPredict(double dt);

    /**
     * Kalman filter update step
     */
    void kalmanUpdate(const GPSPoint& measurement);

    /**
     * Calculate meters per degree at current latitude
     */
    void updateMetersPerDegree(double latitude);

    /**
     * Detect GPS jumps (multipath, tunnel exit, etc.)
     */
    bool detectGPSJump(const GPSPoint& new_point);
};

} // namespace shamba

#endif // SHAMBA_GPS_PROCESSOR_H
