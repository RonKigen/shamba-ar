cmake_minimum_required(VERSION 3.22.1)

project(shamba_native VERSION 1.0.0 LANGUAGES CXX C)

# Set C++ standard
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

# OpenCV configuration for Android
set(OpenCV_DIR "C:/Users/ronal/Downloads/OpenCV-android-sdk/sdk/native/jni")

# Find OpenCV package
find_package(OpenCV REQUIRED)

# Include directories
include_directories(
    ${CMAKE_SOURCE_DIR}/src/main/cpp/include
    ${OpenCV_INCLUDE_DIRS}
)

# Add our native library
add_library(shamba_native SHARED
    # Geospatial calculations
    src/main/cpp/geospatial_engine.cpp
    src/main/cpp/polygon_calculator.cpp
    src/main/cpp/gps_processor.cpp
    
    # AR & 3D geometry
    src/main/cpp/point_cloud_processor.cpp
    src/main/cpp/terrain_analyzer.cpp
    
    # Image processing
    src/main/cpp/boundary_detector.cpp
    src/main/cpp/image_analyzer.cpp
    
    # Main FFI interface
    src/main/cpp/ffi_bridge.cpp
)

# Add measurement engine library (separate from shamba_native)
add_library(shamba_measurement_engine SHARED
    # Core measurement engine
    src/main/cpp/measurement_engine.cpp
    src/main/cpp/measurement_engine_jni.cpp
)

# Link libraries
target_link_libraries(shamba_native
    ${OpenCV_LIBS}
    android
    log
    m
)

# Link measurement engine
target_link_libraries(shamba_measurement_engine
    android
    log
    m
)

# Compiler flags
target_compile_options(shamba_native PRIVATE
    -Wall
    -Wextra
    -O3
    -ffast-math
    -fPIC
)
