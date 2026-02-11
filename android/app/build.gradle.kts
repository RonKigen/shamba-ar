plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.shamba.ar"
    compileSdk = 36
    ndkVersion = "27.0.12077973"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.shamba.ar"
        minSdk = 24  // ARCore requires API 24+
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        
        // NDK configuration
        ndk {
            abiFilters += listOf("armeabi-v7a", "arm64-v8a", "x86", "x86_64")
        }
        
        // CMake configuration
        externalNativeBuild {
            cmake {
                cppFlags += "-std=c++17"
                arguments += listOf(
                    "-DANDROID_STL=c++_shared",
                    "-DANDROID_PLATFORM=android-24"
                )
            }
        }
    }
    
    // Link CMakeLists.txt
    externalNativeBuild {
        cmake {
            path = file("CMakeLists.txt")
            version = "3.22.1"
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
            // Disable minification to avoid R8 memory issues
            // Can be re-enabled later with optimized ProGuard rules
            isMinifyEnabled = false
            isShrinkResources = false
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    // ARCore dependency - The heart of ShambaAR
    implementation("com.google.ar:core:1.44.0")
    
    // Sceneform for AR rendering (optional, can use OpenGL directly)
    implementation("com.google.ar.sceneform:core:1.17.1")
    
    // Math & filtering for Kalman filters and accuracy calculations
    implementation("org.apache.commons:commons-math3:3.6.1")
    
    // GPS/Location services for hybrid AR + GNSS
    implementation("com.google.android.gms:play-services-location:21.3.0")
    
    // JSON processing for GeoJSON export
    implementation("org.json:json:20240303")
}
