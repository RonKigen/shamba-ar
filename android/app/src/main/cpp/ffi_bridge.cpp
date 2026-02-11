#include "geospatial_engine.h"
#include "point_cloud_processor.h"
#include "image_analyzer.h"
#include <android/log.h>

#define LOG_TAG "ShambaAR_Native"
#define LOGI(...) __android_log_print(ANDROID_LOG_INFO, LOG_TAG, __VA_ARGS__)
#define LOGE(...) __android_log_print(ANDROID_LOG_ERROR, LOG_TAG, __VA_ARGS__)

// FFI exports for Dart
extern "C" {

// ============ Geospatial Functions ============

__attribute__((visibility("default")))
double ffi_calculate_area(double* latitudes, double* longitudes, int count) {
    if (count < 3) return 0.0;
    
    GPSPoint* points = new GPSPoint[count];
    for (int i = 0; i < count; i++) {
        points[i].latitude = latitudes[i];
        points[i].longitude = longitudes[i];
        points[i].altitude = 0.0;
        points[i].accuracy = 0.0;
    }
    
    double area = calculate_polygon_area(points, count);
    delete[] points;
    
    LOGI("Calculated area: %.2f m²", area);
    return area;
}

__attribute__((visibility("default")))
double ffi_calculate_perimeter(double* latitudes, double* longitudes, int count) {
    if (count < 2) return 0.0;
    
    GPSPoint* points = new GPSPoint[count];
    for (int i = 0; i < count; i++) {
        points[i].latitude = latitudes[i];
        points[i].longitude = longitudes[i];
        points[i].altitude = 0.0;
        points[i].accuracy = 0.0;
    }
    
    double perimeter = calculate_perimeter(points, count);
    delete[] points;
    
    LOGI("Calculated perimeter: %.2f m", perimeter);
    return perimeter;
}

__attribute__((visibility("default")))
double ffi_haversine_distance(double lat1, double lon1, double lat2, double lon2) {
    GPSPoint p1 = {lat1, lon1, 0.0, 0.0};
    GPSPoint p2 = {lat2, lon2, 0.0, 0.0};
    return haversine_distance(&p1, &p2);
}

__attribute__((visibility("default")))
double ffi_meters_to_acres(double square_meters) {
    return meters_to_acres(square_meters);
}

__attribute__((visibility("default")))
double ffi_meters_to_hectares(double square_meters) {
    return meters_to_hectares(square_meters);
}

__attribute__((visibility("default")))
int ffi_calculate_convex_hull(double* in_lats, double* in_lons, int in_count,
                               double* out_lats, double* out_lons, int max_out_count) {
    if (in_count < 3) return 0;
    
    GPSPoint* in_points = new GPSPoint[in_count];
    GPSPoint* out_points = new GPSPoint[max_out_count];
    
    for (int i = 0; i < in_count; i++) {
        in_points[i].latitude = in_lats[i];
        in_points[i].longitude = in_lons[i];
        in_points[i].altitude = 0.0;
        in_points[i].accuracy = 0.0;
    }
    
    int hull_count = calculate_convex_hull(in_points, in_count, out_points);
    
    for (int i = 0; i < hull_count && i < max_out_count; i++) {
        out_lats[i] = out_points[i].latitude;
        out_lons[i] = out_points[i].longitude;
    }
    
    delete[] in_points;
    delete[] out_points;
    
    LOGI("Calculated convex hull: %d points", hull_count);
    return hull_count;
}

// ============ Point Cloud Functions ============

__attribute__((visibility("default")))
float ffi_calculate_slope(float* x, float* y, float* z, int count) {
    if (count < 2) return 0.0f;
    
    Point3D* points = new Point3D[count];
    for (int i = 0; i < count; i++) {
        points[i].x = x[i];
        points[i].y = y[i];
        points[i].z = z[i];
    }
    
    float slope = calculate_slope(points, count);
    delete[] points;
    
    LOGI("Calculated slope: %.2f%%", slope);
    return slope;
}

__attribute__((visibility("default")))
int ffi_smooth_boundary(float* x, float* y, float* z, int count, int window_size) {
    if (count < window_size) return 0;
    
    Point3D* points = new Point3D[count];
    for (int i = 0; i < count; i++) {
        points[i].x = x[i];
        points[i].y = y[i];
        points[i].z = z[i];
    }
    
    int result = smooth_boundary(points, count, window_size);
    
    // Copy back smoothed points
    for (int i = 0; i < count; i++) {
        x[i] = points[i].x;
        y[i] = points[i].y;
        z[i] = points[i].z;
    }
    
    delete[] points;
    return result;
}

__attribute__((visibility("default")))
int ffi_detect_ground_plane(float* x, float* y, float* z, int count, float* plane_eq) {
    if (count < 3) return 0;
    
    Point3D* points = new Point3D[count];
    for (int i = 0; i < count; i++) {
        points[i].x = x[i];
        points[i].y = y[i];
        points[i].z = z[i];
    }
    
    int inliers = detect_ground_plane(points, count, plane_eq);
    delete[] points;
    
    LOGI("Ground plane detected with %d inliers", inliers);
    return inliers;
}

// ============ Image Analysis Functions ============

__attribute__((visibility("default")))
int ffi_detect_boundaries(unsigned char* image_data, int width, int height,
                          float* boundary_points, int* point_count) {
    return detect_boundaries(image_data, width, height, boundary_points, point_count);
}

__attribute__((visibility("default")))
int ffi_analyze_land_features(unsigned char* image_data, int width, int height,
                               char* result_json, int json_size) {
    return analyze_land_features(image_data, width, height, result_json, json_size);
}

__attribute__((visibility("default")))
float ffi_analyze_crop_health(unsigned char* image_data, int width, int height) {
    return analyze_crop_health(image_data, width, height);
}

__attribute__((visibility("default")))
int ffi_enhance_outdoor_image(unsigned char* image_data, int width, int height) {
    return enhance_outdoor_image(image_data, width, height);
}

// ============ Utility Functions ============

__attribute__((visibility("default")))
void ffi_log_message(const char* message) {
    LOGI("%s", message);
}

__attribute__((visibility("default")))
int ffi_get_version() {
    return 100; // Version 1.0.0
}

} // extern "C"
