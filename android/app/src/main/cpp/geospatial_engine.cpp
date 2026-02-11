#include "geospatial_engine.h"
#include <cmath>
#include <vector>
#include <algorithm>

// Earth's radius in meters
const double EARTH_RADIUS = 6371000.0;

// Convert degrees to radians
static inline double deg_to_rad(double degrees) {
    return degrees * M_PI / 180.0;
}

// Haversine formula for distance between two GPS points
double haversine_distance(const GPSPoint* p1, const GPSPoint* p2) {
    // Input validation
    if (p1 == nullptr || p2 == nullptr) return 0.0;
    
    // Validate GPS coordinates
    if (p1->latitude < -90.0 || p1->latitude > 90.0 ||
        p1->longitude < -180.0 || p1->longitude > 180.0 ||
        p2->latitude < -90.0 || p2->latitude > 90.0 ||
        p2->longitude < -180.0 || p2->longitude > 180.0) {
        return 0.0;
    }
    
    double lat1 = deg_to_rad(p1->latitude);
    double lat2 = deg_to_rad(p2->latitude);
    double lon1 = deg_to_rad(p1->longitude);
    double lon2 = deg_to_rad(p2->longitude);
    
    double dlat = lat2 - lat1;
    double dlon = lon2 - lon1;
    
    double a = sin(dlat/2) * sin(dlat/2) +
               cos(lat1) * cos(lat2) *
               sin(dlon/2) * sin(dlon/2);
    
    double c = 2 * atan2(sqrt(a), sqrt(1-a));
    
    return EARTH_RADIUS * c;
}

// Calculate polygon area using spherical excess formula
double calculate_polygon_area(const GPSPoint* points, int count) {
    // Input validation
    if (points == nullptr || count < 3) return 0.0;
    
    // Validate GPS coordinates are within valid ranges
    for (int i = 0; i < count; i++) {
        if (points[i].latitude < -90.0 || points[i].latitude > 90.0 ||
            points[i].longitude < -180.0 || points[i].longitude > 180.0) {
            return 0.0; // Invalid coordinates
        }
    }
    
    double area = 0.0;
    
    // Use simple planar approximation for small areas (< 10km)
    // For larger areas, use spherical calculations
    
    // Calculate centroid
    double center_lat = 0.0, center_lon = 0.0;
    for (int i = 0; i < count; i++) {
        center_lat += points[i].latitude;
        center_lon += points[i].longitude;
    }
    center_lat /= count;
    center_lon /= count;
    
    // Convert to local planar coordinates (meters from centroid)
    std::vector<double> x(count), y(count);
    double lat_rad = deg_to_rad(center_lat);
    
    for (int i = 0; i < count; i++) {
        double dlat = deg_to_rad(points[i].latitude - center_lat);
        double dlon = deg_to_rad(points[i].longitude - center_lon);
        
        x[i] = EARTH_RADIUS * dlon * cos(lat_rad);
        y[i] = EARTH_RADIUS * dlat;
    }
    
    // Shoelace formula on planar coordinates
    for (int i = 0; i < count; i++) {
        int j = (i + 1) % count;
        area += x[i] * y[j] - x[j] * y[i];
    }
    
    return fabs(area) / 2.0;
}

// Calculate perimeter
double calculate_perimeter(const GPSPoint* points, int count) {
    // Input validation
    if (points == nullptr || count < 2) return 0.0;
    
    double perimeter = 0.0;
    for (int i = 0; i < count; i++) {
        int j = (i + 1) % count;
        perimeter += haversine_distance(&points[i], &points[j]);
    }
    
    return perimeter;
}

// Point-in-polygon test using ray casting
static bool point_in_polygon(const GPSPoint* point, const GPSPoint* polygon, int count) {
    // Input validation
    if (point == nullptr || polygon == nullptr || count < 3) {
        return false;
    }
    
    bool inside = false;
    double x = point->longitude;
    double y = point->latitude;
    
    for (int i = 0, j = count - 1; i < count; j = i++) {
        double xi = polygon[i].longitude;
        double yi = polygon[i].latitude;
        double xj = polygon[j].longitude;
        double yj = polygon[j].latitude;
        
        bool intersect = ((yi > y) != (yj > y)) &&
                        (x < (xj - xi) * (y - yi) / (yj - yi) + xi);
        if (intersect) inside = !inside;
    }
    
    return inside;
}

// Detect polygon overlap
int detect_overlap(const Polygon* poly1, const Polygon* poly2, double* overlap_area) {
    // Input validation
    if (poly1 == nullptr || poly2 == nullptr || overlap_area == nullptr) {
        return 0;
    }
    
    if (poly1->points == nullptr || poly2->points == nullptr ||
        poly1->count < 3 || poly2->count < 3) {
        *overlap_area = 0.0;
        return 0;
    }
    
    // Simple overlap detection: check if any vertices are inside the other polygon
    int overlap_count = 0;
    
    for (int i = 0; i < poly1->count; i++) {
        if (point_in_polygon(&poly1->points[i], poly2->points, poly2->count)) {
            overlap_count++;
        }
    }
    
    for (int i = 0; i < poly2->count; i++) {
        if (point_in_polygon(&poly2->points[i], poly1->points, poly1->count)) {
            overlap_count++;
        }
    }
    
    // Simplified - full overlap calculation requires polygon clipping
    // For production, consider using a proper polygon clipping library
    *overlap_area = 0.0;
    
    return overlap_count > 0 ? 1 : 0;
}

// Cross product for convex hull
static double cross_product(const GPSPoint* O, const GPSPoint* A, const GPSPoint* B) {
    return (A->longitude - O->longitude) * (B->latitude - O->latitude) -
           (A->latitude - O->latitude) * (B->longitude - O->longitude);
}

// Calculate convex hull using Andrew's monotone chain algorithm
int calculate_convex_hull(const GPSPoint* points, int count, GPSPoint* hull_points) {
    // Input validation
    if (points == nullptr || hull_points == nullptr || count < 1) {
        return 0;
    }
    
    if (count < 3) {
        for (int i = 0; i < count; i++) {
            hull_points[i] = points[i];
        }
        return count;
    }
    
    std::vector<GPSPoint> sorted_points(points, points + count);
    
    // Sort points lexicographically
    std::sort(sorted_points.begin(), sorted_points.end(), 
              [](const GPSPoint& a, const GPSPoint& b) {
                  return a.longitude < b.longitude || 
                         (a.longitude == b.longitude && a.latitude < b.latitude);
              });
    
    std::vector<GPSPoint> hull;
    
    // Build lower hull
    for (int i = 0; i < count; i++) {
        while (hull.size() >= 2 && 
               cross_product(&hull[hull.size()-2], &hull[hull.size()-1], &sorted_points[i]) <= 0) {
            hull.pop_back();
        }
        hull.push_back(sorted_points[i]);
    }
    
    // Build upper hull
    int lower_size = hull.size();
    for (int i = count - 2; i >= 0; i--) {
        while (hull.size() > lower_size && 
               cross_product(&hull[hull.size()-2], &hull[hull.size()-1], &sorted_points[i]) <= 0) {
            hull.pop_back();
        }
        hull.push_back(sorted_points[i]);
    }
    
    hull.pop_back(); // Remove duplicate point
    
    // Copy to output
    int hull_count = hull.size();
    for (int i = 0; i < hull_count; i++) {
        hull_points[i] = hull[i];
    }
    
    return hull_count;
}

// Unit conversions
double meters_to_acres(double square_meters) {
    // Validate input
    if (square_meters < 0.0 || !std::isfinite(square_meters)) {
        return 0.0;
    }
    return square_meters / 4046.86;
}

double meters_to_hectares(double square_meters) {
    // Validate input
    if (square_meters < 0.0 || !std::isfinite(square_meters)) {
        return 0.0;
    }
    return square_meters / 10000.0;
}
