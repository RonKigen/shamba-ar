# CMakeLists.txt for ShambaAR Native Measurement Engine
cmake_minimum_required(VERSION 3.18.1)

project(shamba_measurement_engine)

# Set C++ standard
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# Build the measurement engine library
add_library(
    # Library name
    shamba_measurement_engine
    
    # Library type (SHARED = .so)
    SHARED
    
    # Source files
    measurement_engine.cpp
    measurement_engine_jni.cpp
)

# Find required libraries
find_library(
    # Library name
    log-lib
    
    # Library path
    log
)

# Link libraries
target_link_libraries(
    shamba_measurement_engine
    ${log-lib}
)

# Export JNI functions
set_target_properties(
    shamba_measurement_engine
    PROPERTIES
    LINK_FLAGS "-Wl,--export-dynamic"
)
