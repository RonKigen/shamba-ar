#include "point_cloud_processor.h"
#include <cmath>
#include <vector>
#include <algorithm>

// RANSAC for plane detection
int detect_ground_plane(const Point3D* points, int count, float* plane_equation) {
    if (count < 3) return 0;
    
    const int max_iterations = 100;
    const float threshold = 0.1f; // 10cm threshold
    int best_inliers = 0;
    float best_plane[4] = {0, 0, 1, 0}; // Default horizontal plane
    
    for (int iter = 0; iter < max_iterations; iter++) {
        // Randomly select 3 points
        int idx1 = rand() % count;
        int idx2 = rand() % count;
        int idx3 = rand() % count;
        
        if (idx1 == idx2 || idx2 == idx3 || idx1 == idx3) continue;
        
        Point3D p1 = points[idx1];
        Point3D p2 = points[idx2];
        Point3D p3 = points[idx3];
        
        // Calculate plane normal using cross product
        float v1x = p2.x - p1.x;
        float v1y = p2.y - p1.y;
        float v1z = p2.z - p1.z;
        
        float v2x = p3.x - p1.x;
        float v2y = p3.y - p1.y;
        float v2z = p3.z - p1.z;
        
        float nx = v1y * v2z - v1z * v2y;
        float ny = v1z * v2x - v1x * v2z;
        float nz = v1x * v2y - v1y * v2x;
        
        float norm = sqrt(nx*nx + ny*ny + nz*nz);
        if (norm < 0.0001f) continue;
        
        nx /= norm;
        ny /= norm;
        nz /= norm;
        
        float d = -(nx * p1.x + ny * p1.y + nz * p1.z);
        
        // Count inliers
        int inliers = 0;
        for (int i = 0; i < count; i++) {
            float distance = fabs(nx * points[i].x + ny * points[i].y + 
                                 nz * points[i].z + d);
            if (distance < threshold) {
                inliers++;
            }
        }
        
        if (inliers > best_inliers) {
            best_inliers = inliers;
            best_plane[0] = nx;
            best_plane[1] = ny;
            best_plane[2] = nz;
            best_plane[3] = d;
        }
    }
    
    // Copy best plane to output
    plane_equation[0] = best_plane[0];
    plane_equation[1] = best_plane[1];
    plane_equation[2] = best_plane[2];
    plane_equation[3] = best_plane[3];
    
    return best_inliers;
}

// Smooth boundary using moving average
int smooth_boundary(Point3D* points, int count, int window_size) {
    if (count < window_size || window_size < 2) return 0;
    
    std::vector<Point3D> smoothed(count);
    int half_window = window_size / 2;
    
    for (int i = 0; i < count; i++) {
        float sum_x = 0, sum_y = 0, sum_z = 0;
        int samples = 0;
        
        for (int j = -half_window; j <= half_window; j++) {
            int idx = (i + j + count) % count;
            sum_x += points[idx].x;
            sum_y += points[idx].y;
            sum_z += points[idx].z;
            samples++;
        }
        
        smoothed[i].x = sum_x / samples;
        smoothed[i].y = sum_y / samples;
        smoothed[i].z = sum_z / samples;
    }
    
    // Copy back
    for (int i = 0; i < count; i++) {
        points[i] = smoothed[i];
    }
    
    return count;
}

// Calculate slope from point cloud
float calculate_slope(const Point3D* points, int count) {
    if (count < 2) return 0.0f;
    
    // Find min and max elevation
    float min_z = points[0].z;
    float max_z = points[0].z;
    float min_x = points[0].x;
    float max_x = points[0].x;
    float min_y = points[0].y;
    float max_y = points[0].y;
    
    for (int i = 1; i < count; i++) {
        if (points[i].z < min_z) min_z = points[i].z;
        if (points[i].z > max_z) max_z = points[i].z;
        if (points[i].x < min_x) min_x = points[i].x;
        if (points[i].x > max_x) max_x = points[i].x;
        if (points[i].y < min_y) min_y = points[i].y;
        if (points[i].y > max_y) max_y = points[i].y;
    }
    
    float elevation_diff = max_z - min_z;
    float horizontal_dist = sqrt((max_x - min_x) * (max_x - min_x) + 
                                 (max_y - min_y) * (max_y - min_y));
    
    if (horizontal_dist < 0.001f) return 0.0f;
    
    // Return slope as percentage
    return (elevation_diff / horizontal_dist) * 100.0f;
}

// Detect terrain irregularities
int detect_irregularities(const Point3D* points, int count, float threshold) {
    if (count < 3) return 0;
    
    int irregularity_count = 0;
    
    // Calculate average elevation
    float avg_z = 0.0f;
    for (int i = 0; i < count; i++) {
        avg_z += points[i].z;
    }
    avg_z /= count;
    
    // Count points that deviate significantly from average
    for (int i = 0; i < count; i++) {
        if (fabs(points[i].z - avg_z) > threshold) {
            irregularity_count++;
        }
    }
    
    return irregularity_count;
}
