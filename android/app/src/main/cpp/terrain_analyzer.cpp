// Terrain analysis from DEM data
#include "point_cloud_processor.h"
#include <vector>
#include <cmath>

// Analyze terrain slope and aspect from DEM grid
int analyze_terrain_grid(const float* elevation_grid, int width, int height,
                         float cell_size, float* slope_grid, float* aspect_grid) {
    if (width < 3 || height < 3) return 0;
    
    // Calculate slope and aspect using Horn's method
    for (int y = 1; y < height - 1; y++) {
        for (int x = 1; x < width - 1; x++) {
            int idx = y * width + x;
            
            // Get 3x3 neighborhood
            float z1 = elevation_grid[(y-1)*width + (x-1)];
            float z2 = elevation_grid[(y-1)*width + x];
            float z3 = elevation_grid[(y-1)*width + (x+1)];
            float z4 = elevation_grid[y*width + (x-1)];
            float z6 = elevation_grid[y*width + (x+1)];
            float z7 = elevation_grid[(y+1)*width + (x-1)];
            float z8 = elevation_grid[(y+1)*width + x];
            float z9 = elevation_grid[(y+1)*width + (x+1)];
            
            // Calculate gradients
            float dz_dx = ((z3 + 2*z6 + z9) - (z1 + 2*z4 + z7)) / (8 * cell_size);
            float dz_dy = ((z7 + 2*z8 + z9) - (z1 + 2*z2 + z3)) / (8 * cell_size);
            
            // Slope in degrees
            float slope_rad = atan(sqrt(dz_dx*dz_dx + dz_dy*dz_dy));
            slope_grid[idx] = slope_rad * 180.0f / M_PI;
            
            // Aspect in degrees (0-360, 0=North, 90=East)
            float aspect_rad = atan2(dz_dy, -dz_dx);
            aspect_grid[idx] = fmod(aspect_rad * 180.0f / M_PI + 360.0f, 360.0f);
        }
    }
    
    return 1;
}
