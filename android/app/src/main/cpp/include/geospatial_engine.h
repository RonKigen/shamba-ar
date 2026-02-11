#ifndef GEOSPATIAL_ENGINE_H
#define GEOSPATIAL_ENGINE_H

#ifdef __cplusplus
extern "C" {
#endif

// High-precision GPS point structure
typedef struct {
    double latitude;
    double longitude;
    double altitude;
    double accuracy;
} GPSPoint;

// Polygon structure
typedef struct {
    GPSPoint* points;
    int count;
} Polygon;

// Calculate polygon area in square meters using Haversine formula
double calculate_polygon_area(const GPSPoint* points, int count);

// Calculate perimeter in meters
double calculate_perimeter(const GPSPoint* points, int count);

// Calculate distance between two GPS points in meters
double haversine_distance(const GPSPoint* p1, const GPSPoint* p2);

// Detect polygon overlap for dispute visualization
int detect_overlap(const Polygon* poly1, const Polygon* poly2, double* overlap_area);

// Calculate convex hull for boundary points
int calculate_convex_hull(const GPSPoint* points, int count, GPSPoint* hull_points);

// Convert square meters to acres
double meters_to_acres(double square_meters);

// Convert square meters to hectares
double meters_to_hectares(double square_meters);

#ifdef __cplusplus
}
#endif

#endif // GEOSPATIAL_ENGINE_H
