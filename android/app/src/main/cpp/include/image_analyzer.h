#ifndef IMAGE_ANALYZER_H
#define IMAGE_ANALYZER_H

#ifdef __cplusplus
extern "C" {
#endif

// Detect land boundaries from image
int detect_boundaries(const unsigned char* image_data, int width, int height, 
                      float* boundary_points, int* point_count);

// Analyze land features from aerial/ground photos
int analyze_land_features(const unsigned char* image_data, int width, int height,
                          char* result_json, int json_buffer_size);

// Enhance image for outdoor visibility
int enhance_outdoor_image(unsigned char* image_data, int width, int height);

// Detect crop health from image (RGB analysis)
float analyze_crop_health(const unsigned char* image_data, int width, int height);

#ifdef __cplusplus
}
#endif

#endif // IMAGE_ANALYZER_H
