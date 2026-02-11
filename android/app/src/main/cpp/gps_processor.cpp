#include "gps_processor.h"
#include <cmath>
#include <algorithm>
#include <android/log.h>

#define LOG_TAG "ShambaGPS"
#define LOGI(...) __android_log_print(ANDROID_LOG_INFO, LOG_TAG, __VA_ARGS__)
#define LOGE(...) __android_log_print(ANDROID_LOG_ERROR, LOG_TAG, __VA_ARGS__)

namespace shamba {

// Constants
constexpr double EARTH_RADIUS_METERS = 6371000.0;
constexpr double PI = 3.14159265358979323846;
constexpr double GPS_ACCURACY_THRESHOLD = 5.0;  // 5m for rural land
constexpr double KALMAN_PROCESS_NOISE = 0.1;    // Process noise covariance
constexpr double KALMAN_MEASUREMENT_NOISE = 2.0; // Measurement noise covariance
constexpr double GPS_JUMP_THRESHOLD = 20.0;     // 20m sudden jump = multipath

GPSProcessor::GPSProcessor() {
    // Initialize Kalman state
    kalman_state_ = {0.0, 0.0, 0.0, 0.0, 1000.0, 1000.0, 0};
    
    // Default transformation parameters (updated when ground zero set)
    meters_per_degree_lat_ = 111320.0;  // Approximate at equator
    meters_per_degree_lon_ = 111320.0;
    heading_offset_ = 0.0;
}

void GPSProcessor::setGroundZero(const GPSPoint& gps, const ARPoint& ar) {
    ground_zero_gps_ = gps;
    ground_zero_ar_ = ar;
    ground_zero_set_ = true;

    // Initialize Kalman filter at ground zero
    kalman_state_.lat = gps.latitude;
    kalman_state_.lon = gps.longitude;
    kalman_state_.lat_velocity = 0.0;
    kalman_state_.lon_velocity = 0.0;
    kalman_state_.lat_variance = gps.accuracy * gps.accuracy;
    kalman_state_.lon_variance = gps.accuracy * gps.accuracy;
    kalman_state_.last_update = gps.timestamp;

    // Calculate meters per degree at this latitude
    updateMetersPerDegree(gps.latitude);

    LOGI("Ground zero set: GPS(%.6f, %.6f) AR(%.2f, %.2f)", 
         gps.latitude, gps.longitude, ar.x, ar.z);
}

void GPSProcessor::updateMetersPerDegree(double latitude) {
    // Meters per degree latitude (constant)
    meters_per_degree_lat_ = 111320.0;

    // Meters per degree longitude (varies with latitude)
    double lat_rad = latitude * PI / 180.0;
    meters_per_degree_lon_ = 111320.0 * std::cos(lat_rad);
}

GPSProcessor::GPSPoint GPSProcessor::processGPS(const GPSPoint& gps) {
    // Detect GPS jumps (multipath interference)
    if (ground_zero_set_ && detectGPSJump(gps)) {
        LOGI("GPS jump detected - resetting Kalman filter");
        resetFilter();
        kalman_state_.last_update = gps.timestamp;
        return gps;  // Return raw GPS after jump
    }

    // Calculate time delta
    double dt = (gps.timestamp - kalman_state_.last_update) / 1000.0;
    if (dt <= 0 || dt > 10.0) {
        // Invalid time delta or gap too large
        kalman_state_.last_update = gps.timestamp;
        return gps;
    }

    // Kalman filter: Predict
    kalmanPredict(dt);

    // Kalman filter: Update with measurement
    kalmanUpdate(gps);

    kalman_state_.last_update = gps.timestamp;

    // Return filtered GPS
    GPSPoint filtered;
    filtered.latitude = kalman_state_.lat;
    filtered.longitude = kalman_state_.lon;
    filtered.altitude = gps.altitude;  // No filtering on altitude (barometer noise)
    filtered.accuracy = std::sqrt(kalman_state_.lat_variance);
    filtered.timestamp = gps.timestamp;

    return filtered;
}

void GPSProcessor::kalmanPredict(double dt) {
    // State prediction: position += velocity * dt
    kalman_state_.lat += kalman_state_.lat_velocity * dt;
    kalman_state_.lon += kalman_state_.lon_velocity * dt;

    // Variance prediction: uncertainty increases with time
    kalman_state_.lat_variance += KALMAN_PROCESS_NOISE * dt;
    kalman_state_.lon_variance += KALMAN_PROCESS_NOISE * dt;
}

void GPSProcessor::kalmanUpdate(const GPSPoint& measurement) {
    // Measurement noise (from GPS accuracy)
    double measurement_noise = std::max(static_cast<double>(measurement.accuracy * measurement.accuracy),
                                       KALMAN_MEASUREMENT_NOISE);

    // Kalman gain
    double k_lat = kalman_state_.lat_variance / 
                  (kalman_state_.lat_variance + measurement_noise);
    double k_lon = kalman_state_.lon_variance / 
                  (kalman_state_.lon_variance + measurement_noise);

    // Update state with measurement
    double lat_innovation = measurement.latitude - kalman_state_.lat;
    double lon_innovation = measurement.longitude - kalman_state_.lon;

    kalman_state_.lat += k_lat * lat_innovation;
    kalman_state_.lon += k_lon * lon_innovation;

    // Update velocity estimate (simple derivative)
    kalman_state_.lat_velocity = lat_innovation * 0.1;  // Smoothed derivative
    kalman_state_.lon_velocity = lon_innovation * 0.1;

    // Update variance (uncertainty decreases with measurement)
    kalman_state_.lat_variance *= (1.0 - k_lat);
    kalman_state_.lon_variance *= (1.0 - k_lon);
}

bool GPSProcessor::detectGPSJump(const GPSPoint& new_point) {
    if (!ground_zero_set_) return false;

    GPSPoint current;
    current.latitude = kalman_state_.lat;
    current.longitude = kalman_state_.lon;

    double distance = calculateDistance(current, new_point);
    return (distance > GPS_JUMP_THRESHOLD);
}

GPSProcessor::FusedPoint GPSProcessor::fuseCoordinates(const GPSPoint& gps, 
                                                       const ARPoint& ar) {
    if (!ground_zero_set_) {
        LOGE("Ground zero not set - cannot fuse coordinates");
        FusedPoint error = {0, 0, 0, 0, 0, 0, 0.0f};
        return error;
    }

    // Process GPS through Kalman filter
    GPSPoint filtered_gps = processGPS(gps);

    // Calculate AR displacement from ground zero
    float dx_ar = ar.x - ground_zero_ar_.x;
    float dz_ar = ar.z - ground_zero_ar_.z;

    // Convert AR displacement to GPS offset
    double dlat_from_ar = (dz_ar / meters_per_degree_lat_);
    double dlon_from_ar = (dx_ar / meters_per_degree_lon_);

    // Predicted GPS from AR movement
    double predicted_lat = ground_zero_gps_.latitude + dlat_from_ar;
    double predicted_lon = ground_zero_gps_.longitude + dlon_from_ar;

    // Weighted fusion based on GPS accuracy
    // Better GPS = higher GPS weight, worse GPS = higher AR weight
    float gps_weight = std::clamp(5.0f / filtered_gps.accuracy, 0.2f, 0.8f);
    float ar_weight = 1.0f - gps_weight;

    // Fused coordinates
    FusedPoint fused;
    fused.latitude = gps_weight * filtered_gps.latitude + 
                     ar_weight * predicted_lat;
    fused.longitude = gps_weight * filtered_gps.longitude + 
                      ar_weight * predicted_lon;
    fused.altitude = filtered_gps.altitude;
    fused.x_local = ar.x;
    fused.z_local = ar.z;
    
    // Accuracy is the better of GPS and AR-predicted
    float ar_uncertainty = std::sqrt(dx_ar * dx_ar + dz_ar * dz_ar) * 0.02f;  // ~2% error
    fused.accuracy = std::min(filtered_gps.accuracy, ar_uncertainty);
    
    // Confidence score
    fused.confidence = std::clamp(1.0f - (filtered_gps.accuracy / 10.0f), 0.0f, 1.0f);

    LOGI("Fused: GPS(%.6f,%.6f) AR(%.2f,%.2f) -> (%.6f,%.6f) acc=%.2fm conf=%.2f",
         filtered_gps.latitude, filtered_gps.longitude,
         ar.x, ar.z,
         fused.latitude, fused.longitude,
         fused.accuracy, fused.confidence);

    return fused;
}

GPSProcessor::GPSPoint GPSProcessor::arToGPS(float x, float z) {
    if (!ground_zero_set_) {
        LOGE("Ground zero not set - cannot convert AR to GPS");
        return {0, 0, 0, 0, 0};
    }

    // Calculate AR displacement from ground zero
    float dx = x - ground_zero_ar_.x;
    float dz = z - ground_zero_ar_.z;

    // Convert to GPS offset
    double dlat = (dz / meters_per_degree_lat_);
    double dlon = (dx / meters_per_degree_lon_);

    GPSPoint result;
    result.latitude = ground_zero_gps_.latitude + dlat;
    result.longitude = ground_zero_gps_.longitude + dlon;
    result.altitude = ground_zero_gps_.altitude;
    result.accuracy = std::sqrt(dx * dx + dz * dz) * 0.02f;  // 2% AR error estimate
    result.timestamp = std::chrono::system_clock::now().time_since_epoch().count() / 1000000;

    return result;
}

double GPSProcessor::calculateDistance(const GPSPoint& p1, const GPSPoint& p2) {
    // Haversine formula for great circle distance
    double lat1_rad = p1.latitude * PI / 180.0;
    double lat2_rad = p2.latitude * PI / 180.0;
    double dlat = (p2.latitude - p1.latitude) * PI / 180.0;
    double dlon = (p2.longitude - p1.longitude) * PI / 180.0;

    double a = std::sin(dlat / 2.0) * std::sin(dlat / 2.0) +
               std::cos(lat1_rad) * std::cos(lat2_rad) *
               std::sin(dlon / 2.0) * std::sin(dlon / 2.0);

    double c = 2.0 * std::atan2(std::sqrt(a), std::sqrt(1.0 - a));

    return EARTH_RADIUS_METERS * c;
}

bool GPSProcessor::isAccuracyAcceptable(float accuracy) {
    return accuracy <= GPS_ACCURACY_THRESHOLD;
}

void GPSProcessor::resetFilter() {
    kalman_state_.lat_variance = 1000.0;
    kalman_state_.lon_variance = 1000.0;
    kalman_state_.lat_velocity = 0.0;
    kalman_state_.lon_velocity = 0.0;
}

} // namespace shamba
