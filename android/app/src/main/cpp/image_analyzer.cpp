#include "image_analyzer.h"
#include <opencv2/opencv.hpp>
#include <vector>
#include <cstring>

using namespace cv;

// Detect boundaries from image using Canny edge detection
int detect_boundaries(const unsigned char* image_data, int width, int height, 
                      float* boundary_points, int* point_count) {
    // Input validation
    if (image_data == nullptr || boundary_points == nullptr || point_count == nullptr) {
        if (point_count != nullptr) *point_count = 0;
        return 0;
    }
    
    if (width <= 0 || height <= 0 || *point_count <= 0) {
        *point_count = 0;
        return 0;
    }
    
    // Validate reasonable image dimensions
    if (width > 10000 || height > 10000) {
        *point_count = 0;
        return 0;
    }
    
    try {
        // Create OpenCV Mat from raw data
        Mat image(height, width, CV_8UC3, (void*)image_data);
        Mat gray, edges, contours_image;
        
        // Convert to grayscale
        cvtColor(image, gray, COLOR_BGR2GRAY);
        
        // Apply Gaussian blur
        GaussianBlur(gray, gray, Size(5, 5), 1.5);
        
        // Canny edge detection
        Canny(gray, edges, 50, 150);
        
        // Find contours
        std::vector<std::vector<Point>> contours;
        findContours(edges, contours, RETR_EXTERNAL, CHAIN_APPROX_SIMPLE);
        
        if (contours.empty()) {
            *point_count = 0;
            return 0;
        }
        
        // Find largest contour (assumed to be the land boundary)
        int largest_idx = 0;
        double largest_area = contourArea(contours[0]);
        
        for (size_t i = 1; i < contours.size(); i++) {
            double area = contourArea(contours[i]);
            if (area > largest_area) {
                largest_area = area;
                largest_idx = i;
            }
        }
        
        // Approximate polygon
        std::vector<Point> approx;
        double epsilon = 0.02 * arcLength(contours[largest_idx], true);
        approxPolyDP(contours[largest_idx], approx, epsilon, true);
        
        // Copy points to output (convert to normalized coordinates)
        int num_points = std::min((int)approx.size(), *point_count / 2);
        for (int i = 0; i < num_points; i++) {
            boundary_points[i * 2] = (float)approx[i].x / width;
            boundary_points[i * 2 + 1] = (float)approx[i].y / height;
        }
        
        *point_count = num_points;
        return 1;
        
    } catch (const std::exception& e) {
        *point_count = 0;
        return 0;
    }
}

// Analyze land features (vegetation, water, soil)
int analyze_land_features(const unsigned char* image_data, int width, int height,
                          char* result_json, int json_buffer_size) {
    // Input validation
    if (image_data == nullptr || result_json == nullptr || json_buffer_size < 50) {
        if (result_json != nullptr && json_buffer_size > 0) {
            strncpy(result_json, "{\"error\":\"Invalid input\"}", json_buffer_size - 1);
            result_json[json_buffer_size - 1] = '\0';
        }
        return 0;
    }
    
    if (width <= 0 || height <= 0) {
        strncpy(result_json, "{\"error\":\"Invalid dimensions\"}", json_buffer_size - 1);
        result_json[json_buffer_size - 1] = '\0';
        return 0;
    }
    
    // Validate reasonable image dimensions
    if (width > 10000 || height > 10000) {
        strncpy(result_json, "{\"error\":\"Image too large\"}", json_buffer_size - 1);
        result_json[json_buffer_size - 1] = '\0';
        return 0;
    }
    
    try {
        Mat image(height, width, CV_8UC3, (void*)image_data);
        Mat hsv;
        
        // Convert to HSV for better color analysis
        cvtColor(image, hsv, COLOR_BGR2HSV);
        
        // Define color ranges for land features
        // Green vegetation: H 35-85, S 40-255, V 40-255
        Scalar lower_green(35, 40, 40);
        Scalar upper_green(85, 255, 255);
        Mat vegetation_mask;
        inRange(hsv, lower_green, upper_green, vegetation_mask);
        
        // Blue/cyan water: H 85-130, S 50-255, V 50-255
        Scalar lower_water(85, 50, 50);
        Scalar upper_water(130, 255, 255);
        Mat water_mask;
        inRange(hsv, lower_water, upper_water, water_mask);
        
        // Brown/tan soil: H 10-25, S 50-200, V 50-200
        Scalar lower_soil(10, 50, 50);
        Scalar upper_soil(25, 200, 200);
        Mat soil_mask;
        inRange(hsv, lower_soil, upper_soil, soil_mask);
        
        // Calculate percentages
        long long total_pixels = static_cast<long long>(width) * height;
        
        // Prevent division by zero
        if (total_pixels <= 0) {
            strncpy(result_json, "{\"error\":\"Invalid pixel count\"}", json_buffer_size - 1);
            result_json[json_buffer_size - 1] = '\0';
            return 0;
        }
        
        int vegetation_pixels = countNonZero(vegetation_mask);
        int water_pixels = countNonZero(water_mask);
        int soil_pixels = countNonZero(soil_mask);
        
        float vegetation_pct = (float)vegetation_pixels / total_pixels * 100.0f;
        float water_pct = (float)water_pixels / total_pixels * 100.0f;
        float soil_pct = (float)soil_pixels / total_pixels * 100.0f;
        
        // Format JSON result
        snprintf(result_json, json_buffer_size,
                 "{\"vegetation\":%.2f,\"water\":%.2f,\"soil\":%.2f}",
                 vegetation_pct, water_pct, soil_pct);
        
        return 1;
        
    } catch (const std::exception& e) {
        strncpy(result_json, "{\"error\":\"Analysis failed\"}", json_buffer_size - 1);
        result_json[json_buffer_size - 1] = '\0';
        return 0;
    }
}

// Enhance image for outdoor visibility (increase contrast and brightness)
int enhance_outdoor_image(unsigned char* image_data, int width, int height) {
    // Input validation
    if (image_data == nullptr || width <= 0 || height <= 0) {
        return 0;
    }
    
    // Validate reasonable image dimensions
    if (width > 10000 || height > 10000) {
        return 0; // Image too large
    }
    
    try {
        Mat image(height, width, CV_8UC3, image_data);
        
        // Apply CLAHE (Contrast Limited Adaptive Histogram Equalization)
        Mat lab;
        cvtColor(image, lab, COLOR_BGR2Lab);
        
        std::vector<Mat> lab_channels;
        split(lab, lab_channels);
        
        // Validate channels
        if (lab_channels.size() != 3 || lab_channels[0].empty()) {
            return 0;
        }
        
        Ptr<CLAHE> clahe = createCLAHE();
        clahe->setClipLimit(2.0);
        clahe->apply(lab_channels[0], lab_channels[0]);
        
        merge(lab_channels, lab);
        cvtColor(lab, image, COLOR_Lab2BGR);
        
        // Increase brightness slightly
        image.convertTo(image, -1, 1.1, 15); // 10% contrast, +15 brightness
        
        // Validate image before copying
        if (image.empty() || !image.isContinuous()) {
            return 0;
        }
        
        // Copy back to original buffer with size validation
        size_t data_size = static_cast<size_t>(width) * height * 3;
        if (data_size == image.total() * image.elemSize()) {
            memcpy(image_data, image.data, data_size);
        } else {
            return 0;
        }
        
        return 1;
        
    } catch (const std::exception& e) {
        return 0;
    }
}

// Analyze crop health using NDVI-like calculation (simplified for RGB)
float analyze_crop_health(const unsigned char* image_data, int width, int height) {
    // Input validation
    if (image_data == nullptr || width <= 0 || height <= 0) {
        return 0.0f;
    }
    
    // Validate reasonable image dimensions (prevent memory issues)
    if (width > 10000 || height > 10000) {
        return 0.0f; // Image too large
    }
    
    try {
        Mat image(height, width, CV_8UC3, (void*)image_data);
        
        // Split channels
        std::vector<Mat> channels;
        split(image, channels);
        
        // Validate channels were split correctly
        if (channels.size() != 3 || channels[0].empty() || 
            channels[1].empty() || channels[2].empty()) {
            return 0.0f;
        }
        
        Mat blue = channels[0];
        Mat green = channels[1];
        Mat red = channels[2];
        
        // Calculate simple vegetation index: (Green - Red) / (Green + Red)
        // This is a simplified RGB-based NDVI
        Mat green_f, red_f;
        green.convertTo(green_f, CV_32F);
        red.convertTo(red_f, CV_32F);
        
        Mat numerator = green_f - red_f;
        Mat denominator = green_f + red_f + 0.0001f; // Avoid division by zero
        
        Mat vi = numerator / denominator;
        
        // Calculate average vegetation index
        Scalar mean_vi = mean(vi);
        float health_score = (float)mean_vi[0];
        
        // Normalize to 0-100 scale
        health_score = (health_score + 1.0f) / 2.0f * 100.0f;
        health_score = std::max(0.0f, std::min(100.0f, health_score));
        
        return health_score;
        
    } catch (const std::exception& e) {
        return 0.0f;
    }
}
