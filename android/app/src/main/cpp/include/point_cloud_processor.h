#ifndef POINT_CLOUD_PROCESSOR_H
#define POINT_CLOUD_PROCESSOR_H

#ifdef __cplusplus
extern "C" {
#endif

// 3D point structure for AR point clouds
typedef struct {
    float x;
    float y;
    float z;
} Point3D;

// Process AR point cloud for plane detection
int detect_ground_plane(const Point3D* points, int count, float* plane_equation);

// Smooth boundary points using moving average
int smooth_boundary(Point3D* points, int count, int window_size);

// Calculate slope from point cloud
float calculate_slope(const Point3D* points, int count);

// Detect terrain irregularities
int detect_irregularities(const Point3D* points, int count, float threshold);

#ifdef __cplusplus
}
#endif

#endif // POINT_CLOUD_PROCESSOR_H
