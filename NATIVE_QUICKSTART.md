# Quick Start: Using C++ Native Functions in ShambaAR

## 1. Initialize Native Library

In your app's main entry point or before using native functions:

```dart
import 'package:shamba_ar/native/shamba_native.dart';

void main() {
  // Initialize native library
  ShambaARNative.initialize();
  
  runApp(MyApp());
}
```

## 2. Calculate Land Area (Fast!)

Instead of iterating through GPS points in Dart, use the native implementation:

```dart
import 'package:shamba_ar/native/geospatial_engine.dart';

// Your GPS boundary points
List<double> latitudes = [-1.2921, -1.2922, -1.2923, -1.2922];
List<double> longitudes = [36.8219, 36.8220, 36.8219, 36.8218];

// Calculate area in square meters (100x faster than Dart!)
double areaM2 = GeospatialEngine.calculateArea(latitudes, longitudes);

// Convert to acres
double areaAcres = GeospatialEngine.metersToAcres(areaM2);

// Convert to hectares
double areaHectares = GeospatialEngine.metersToHectares(areaM2);

print('Area: ${areaM2.toStringAsFixed(2)} m²');
print('Area: ${areaAcres.toStringAsFixed(2)} acres');
print('Area: ${areaHectares.toStringAsFixed(2)} hectares');
```

## 3. Calculate Perimeter

```dart
import 'package:shamba_ar/native/geospatial_engine.dart';

double perimeter = GeospatialEngine.calculatePerimeter(latitudes, longitudes);
print('Perimeter: ${perimeter.toStringAsFixed(2)} m');

// Calculate fence posts needed (every 3 meters)
int fencePosts = (perimeter / 3).ceil();
print('Fence posts needed: $fencePosts');
```

## 4. Calculate Distance Between Points

```dart
import 'package:shamba_ar/native/geospatial_engine.dart';

double distance = GeospatialEngine.haversineDistance(
  -1.2921, 36.8219,  // Point A (lat, lon)
  -1.2923, 36.8221   // Point B (lat, lon)
);

print('Distance: ${distance.toStringAsFixed(2)} m');
```

## 5. Simplify Boundaries (Convex Hull)

Remove outlier points and get the convex boundary:

```dart
import 'package:shamba_ar/native/geospatial_engine.dart';

List<Map<String, double>>? hull = GeospatialEngine.calculateConvexHull(
  latitudes,
  longitudes
);

if (hull != null) {
  print('Simplified boundary has ${hull.length} points');
  for (var point in hull) {
    print('Lat: ${point['latitude']}, Lon: ${point['longitude']}');
  }
}
```

## 6. Calculate Terrain Slope

For AR point cloud data or elevation data:

```dart
import 'package:shamba_ar/native/point_cloud_processor.dart';

// AR point cloud or elevation data
List<double> x = [0.0, 1.0, 2.0, 3.0, 4.0];
List<double> y = [0.0, 0.0, 0.0, 0.0, 0.0];
List<double> z = [0.0, 0.5, 1.0, 1.2, 1.5]; // elevation in meters

double slope = PointCloudProcessor.calculateSlope(x, y, z);
print('Terrain slope: ${slope.toStringAsFixed(1)}%');

// Determine land suitability
if (slope < 5) {
  print('Suitable for all crops');
} else if (slope < 15) {
  print('Suitable with terracing');
} else {
  print('Risk of erosion - use for forestry');
}
```

## 7. Smooth AR Boundary Points

Reduce jitter in real-time AR boundary tracking:

```dart
import 'package:shamba_ar/native/point_cloud_processor.dart';

// Your AR boundary points (with some noise)
List<double> x = [...];
List<double> y = [...];
List<double> z = [...];

// Smooth with 5-point moving average window
Map<String, List<double>>? smoothed = PointCloudProcessor.smoothBoundary(
  x, y, z, 
  5  // window size
);

if (smoothed != null) {
  List<double> smoothX = smoothed['x']!;
  List<double> smoothY = smoothed['y']!;
  List<double> smoothZ = smoothed['z']!;
  
  // Use smoothed coordinates for rendering
  drawBoundary(smoothX, smoothY, smoothZ);
}
```

## 8. Detect Ground Plane (AR)

Find the ground plane from ARCore point cloud:

```dart
import 'package:shamba_ar/native/point_cloud_processor.dart';

// ARCore point cloud data
List<double> x = [...];
List<double> y = [...];
List<double> z = [...];

Map<String, dynamic>? plane = PointCloudProcessor.detectGroundPlane(x, y, z);

if (plane != null) {
  List<double> equation = plane['plane_equation'];
  int inliers = plane['inliers'];
  
  print('Ground plane: ${equation[0]}x + ${equation[1]}y + ${equation[2]}z + ${equation[3]} = 0');
  print('Confidence: ${inliers}/${x.length} points');
}
```

## 9. Analyze Land Features from Photo

Detect vegetation, water, and soil from aerial or ground photos:

```dart
import 'dart:typed_data';
import 'package:shamba_ar/native/image_analyzer.dart';
import 'package:image_picker/image_picker.dart';

// Load image from camera or gallery
final XFile? image = await ImagePicker().pickImage(source: ImageSource.camera);
if (image != null) {
  Uint8List imageBytes = await image.readAsBytes();
  
  // Convert to RGB format (width x height x 3 bytes)
  // Assuming you have decoded the image to raw RGB
  Uint8List rgbData = decodeImageToRGB(imageBytes, width, height);
  
  Map<String, double>? features = ImageAnalyzer.analyzeLandFeatures(
    rgbData,
    width,
    height
  );
  
  if (features != null) {
    print('Vegetation: ${features['vegetation']!.toStringAsFixed(1)}%');
    print('Water: ${features['water']!.toStringAsFixed(1)}%');
    print('Soil: ${features['soil']!.toStringAsFixed(1)}%');
  }
}
```

## 10. Analyze Crop Health

Get a 0-100 health score from crop photos:

```dart
import 'package:shamba_ar/native/image_analyzer.dart';

double? healthScore = ImageAnalyzer.analyzeCropHealth(
  rgbImageData,
  width,
  height
);

if (healthScore != null) {
  print('Crop health: ${healthScore.toStringAsFixed(0)}/100');
  
  if (healthScore > 70) {
    print('✅ Healthy crops');
  } else if (healthScore > 40) {
    print('⚠️ Moderate health - check for pests/water');
  } else {
    print('❌ Poor health - immediate action needed');
  }
}
```

## 11. Detect Boundaries from Photo

Automatically detect land boundaries from aerial or ground photos:

```dart
import 'package:shamba_ar/native/image_analyzer.dart';

List<Map<String, double>>? boundaries = ImageAnalyzer.detectBoundaries(
  rgbImageData,
  width,
  height
);

if (boundaries != null) {
  print('Detected ${boundaries.length} boundary points');
  
  // Convert normalized coordinates (0-1) to actual coordinates
  for (var point in boundaries) {
    int pixelX = (point['x']! * width).round();
    int pixelY = (point['y']! * height).round();
    print('Boundary point: ($pixelX, $pixelY)');
  }
}
```

## 12. Enhance Image for Outdoor Viewing

Improve visibility in bright sunlight:

```dart
import 'package:shamba_ar/native/image_analyzer.dart';

// Enhance image in-place
bool success = ImageAnalyzer.enhanceOutdoorImage(
  imageData,  // Modified in place!
  width,
  height
);

if (success) {
  print('✅ Image enhanced for outdoor visibility');
  // Display the enhanced imageData
}
```

## Performance Tips

### ✅ DO: Use Native for Large Datasets
```dart
// For 50+ points, always use native
if (points.length > 50) {
  area = GeospatialEngine.calculateArea(lats, lons);  // Fast!
}
```

### ✅ DO: Batch Operations
```dart
// Calculate area, perimeter, and hull in sequence
area = GeospatialEngine.calculateArea(lats, lons);
perimeter = GeospatialEngine.calculatePerimeter(lats, lons);
hull = GeospatialEngine.calculateConvexHull(lats, lons);
```

### ❌ DON'T: Call Native for Tiny Datasets
```dart
// For 3-5 points, Dart is fine (FFI overhead)
if (points.length <= 5) {
  area = calculateAreaInDart(lats, lons);  // Less overhead
}
```

### ✅ DO: Add Fallbacks
```dart
try {
  area = GeospatialEngine.calculateArea(lats, lons);
} catch (e) {
  // Fallback to Dart implementation
  area = calculateAreaInDart(lats, lons);
}
```

## Error Handling

All native functions are wrapped in try-catch blocks internally and return:
- `0.0` or `null` on error for calculations
- `false` for boolean operations
- Error messages are logged to console with `debugPrint`

Example:
```dart
final area = GeospatialEngine.calculateArea(lats, lons);
if (area == 0.0) {
  // Handle invalid input or error
  showError('Unable to calculate area');
}
```

## Need Help?

- See [CPP_OPENCV_INTEGRATION.md](CPP_OPENCV_INTEGRATION.md) for detailed documentation
- Check function signatures in `lib/native/` directory
- View C++ implementations in `android/app/src/main/cpp/`

---

Happy coding! 🚀
