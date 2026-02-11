# Core Modules Implementation

This directory contains the implementation of all ShambaAR modules as specified in the architecture.

## Directory Structure

```
lib/
├── core/
│   ├── geometry_engine.dart       # Core mathematical engine (The Competitive Moat)
│   └── models.dart                 # Data models and types
├── features/
│   ├── fence_calculator_module.dart       # Fence materials & cost calculation
│   ├── title_deed_matcher_module.dart     # Title deed comparison
│   ├── dispute_visualizer_module.dart     # Boundary dispute detection
│   └── land_insights_module.dart          # Land analysis & recommendations
├── platform/
│   └── ar_bridge.dart              # Flutter ↔ Native ARCore bridge
├── services/
│   └── measurement_service.dart    # High-level measurement orchestration
└── screens/                        # UI screens (already implemented)
```

## Module Overview

### 1. Core Geometry Engine (`geometry_engine.dart`)
**The Competitive Moat** - Pure mathematics, zero dependencies

**Capabilities:**
- Polygon area calculation (Shoelace formula)
- Perimeter calculation
- Point-in-polygon testing (Ray casting)
- Polygon intersection (Sutherland-Hodgman algorithm)
- Distance calculations
- Centroid computation
- Boundary validation
- Self-intersection detection

**Performance:** All operations < 16ms for real-time 60 FPS rendering

**Usage:**
```dart
import 'package:shamba_ar/core/geometry_engine.dart';

final points = [
  Point2D(0, 0),
  Point2D(10, 0),
  Point2D(10, 10),
  Point2D(0, 10),
];

final area = GeometryEngine.calculatePolygonArea(points); // 100.0
final perimeter = GeometryEngine.calculatePerimeter(points); // 40.0
```

### 2. Data Models (`models.dart`)
Core data structures for the entire system

**Models:**
- `Boundary`: Land boundary with 3D points and metadata
- `LandPlot`: Complete plot with boundary and properties
- `Point2D`, `Point3D`: Geometric primitives
- `AccuracyInfo`: GPS/AR accuracy tracking
- `MeasurementSession`: Active measurement state

### 3. ARCore Bridge (`ar_bridge.dart` + `ARCoreModule.kt`)
Platform channel connecting Flutter UI to native ARCore

**Flutter Side (`ar_bridge.dart`):**
- Method channel for commands
- Event channel for AR events
- Type-safe API

**Native Side (`ARCoreModule.kt`):**
- ARCore session management
- 6DoF world tracking
- Plane detection
- Anchor creation
- Camera pose estimation

**Usage:**
```dart
import 'package:shamba_ar/platform/ar_bridge.dart';

// Initialize ARCore
final result = await ARBridge.initializeAR();

// Start tracking
await ARBridge.startTracking();

// Add measurement point
final pointResult = await ARBridge.addPoint();
```

### 4. Fence Calculator Module
Calculate fencing materials and costs

**Features:**
- Multiple fence type presets (barbed wire, chain link, electric, wooden)
- Post calculation based on spacing
- Wire length calculation
- Cost breakdown
- Section-by-section planning

**Usage:**
```dart
import 'package:shamba_ar/features/fence_calculator_module.dart';

final result = FenceCalculatorModule.calculate(
  boundary: myBoundary,
  spec: FenceSpecification(
    name: 'Standard Barbed Wire',
    type: FenceType.barbedWire,
    postSpacing: 2.5,
    numberOfStrands: 5,
    costPerPost: 500,
    costPerMeterOfWire: 150,
  ),
);

print('Total posts: ${result.numberOfPosts}');
print('Total cost: ${result.totalCost}');
```

### 5. Title Deed Matcher Module
Compare measured area with title deed specifications

**Features:**
- Percentage difference calculation
- Match level classification (excellent/good/fair/poor)
- Land status detection (extra land, missing land, exact match)
- Recommendations based on match quality

**Usage:**
```dart
import 'package:shamba_ar/features/title_deed_matcher_module.dart';

final result = TitleDeedMatcherModule.compareWithDeed(
  measuredBoundary: myBoundary,
  titleDeedArea: 4046.86, // 1 acre in m²
  titleDeedNumber: 'LR-12345/678',
);

print('Match level: ${result.matchLevel}'); // excellent/good/fair/poor
print('Difference: ${result.percentDifference}%');
```

### 6. Dispute Visualizer Module
Overlay and analyze multiple boundary claims

**Features:**
- Multi-boundary intersection analysis
- Overlap area calculation
- Severity classification (minor/moderate/serious/critical)
- Dispute level assessment
- Recommendations for resolution

**Usage:**
```dart
import 'package:shamba_ar/features/dispute_visualizer_module.dart';

final result = DisputeVisualizerModule.analyzeDisputes(
  yourMeasurement: myBoundary,
  otherClaims: [
    BoundaryClaim(
      claimant: 'Neighbor John',
      boundary: johnsBoundary,
      claimedAt: DateTime.now(),
    ),
  ],
);

print('Disputes detected: ${result.numberOfDisputes}');
print('Total disputed area: ${result.totalDisputedArea} m²');
```

### 7. Land Insights Module
Terrain analysis and agricultural recommendations

**Features:**
- Slope analysis (using elevation data from ARCore depth API)
- Flood risk assessment
- Land quality scoring (0-100)
- Crop recommendations based on terrain
- Land valuation estimation

**Usage:**
```dart
import 'package:shamba_ar/features/land_insights_module.dart';

final result = LandInsightsModule.generateInsights(
  boundary: myBoundary,
  elevationData: elevationPoints, // Optional 3D points with height
);

print('Quality score: ${result.qualityScore}/100');
print('Average slope: ${result.terrainAnalysis.averageSlope}°');
print('Recommended crops: ${result.cropRecommendations}');
print('Estimated value: ${result.valuation.totalEstimate}');
```

### 8. Measurement Service
High-level orchestration of measurement workflow

**Features:**
- Session management
- AR initialization and tracking
- Point collection with accuracy tracking
- Boundary validation
- Plot creation and storage

**Usage:**
```dart
import 'package:shamba_ar/services/measurement_service.dart';

final service = MeasurementService();

// Start measurement
final session = await service.startSession();

// Add points
await service.addPoint();
await service.addPoint();
await service.addPoint();

// Finish and save
final plot = await service.finishMeasurement(name: 'My Farm Plot');

print('Saved plot: ${plot.boundary.area} m²');
```

## Native Android Implementation

### ARCore Module (`ARCoreModule.kt`)
Located at: `android/app/src/main/kotlin/com/shamba/ar/ARCoreModule.kt`

**Capabilities:**
- ARCore session lifecycle management
- Camera tracking state monitoring
- Plane detection (horizontal and vertical)
- Anchor placement at camera position
- Depth sensing (if device supports)
- Instant placement mode for faster measurements

**Requirements:**
- Minimum Android API 24 (ARCore requirement)
- Camera permission
- ARCore APK installed on device

### Build Configuration
**Updated files:**
- `android/app/build.gradle.kts` - ARCore dependencies, Java 17, API 24+
- `android/app/src/main/AndroidManifest.xml` - Permissions and ARCore metadata
- `android/app/src/main/kotlin/com/shamba/ar/MainActivity.kt` - Plugin registration

## Testing

### Unit Tests
Located at: `test/geometry_engine_test.dart`

**Coverage:**
- Polygon area calculation
- Perimeter calculation
- Point-in-polygon testing
- Intersection area calculation
- Unit conversions
- Boundary validation
- Self-intersection detection

**Run tests:**
```bash
flutter test
```

## Dependencies

### Zero External Math Libraries
The geometry engine is **pure Dart** - no external dependencies for core calculations. This is the competitive moat.

### Only Required Dependencies:
1. **ARCore SDK** (`com.google.ar:core:1.42.0`) - Ground truth for measurements
2. **Flutter Framework** - UI layer
3. **uuid** - ID generation

### Optional:
- **Sceneform** (`com.google.ar.sceneform:core:1.17.1`) - AR rendering (can use OpenGL directly)

## Edge Computing Architecture

**Key Principle:** Each device is a complete, independent computation unit.

**What runs on-device:**
✅ Geometry engine (pure math)
✅ ARCore tracking (Google's SDK)
✅ All feature modules
✅ Data storage (local SQLite via Room)
✅ AR rendering

**What does NOT exist:**
❌ No backend servers
❌ No external APIs
❌ No map tiles
❌ No cloud computation
❌ No authentication servers

**Scalability:**
- 1 user = $0 infrastructure cost
- 100 million users = $0 infrastructure cost
- **Infinite scalability at zero cost**

## Next Steps

### Phase 1: ✅ Complete
- UI design and implementation
- Documentation
- Core module architecture

### Phase 2: ✅ Complete
- Geometry engine implementation
- Data models
- Feature modules (Fence, Deed, Dispute, Insights)
- Platform bridge setup
- Native ARCore module
- Unit tests

### Phase 3: 🔄 In Progress
- Run `flutter pub get` to fetch uuid dependency
- Run `flutter test` to verify geometry engine
- Build Android app with ARCore integration
- Test on ARCore-capable device

### Phase 4: Future
- Database integration (Room DB)
- UI integration with new modules
- AR rendering optimization
- Camera preview integration
- Additional feature modules (farm planner, etc.)

## Getting Started

1. **Add uuid dependency:**
```yaml
# pubspec.yaml
dependencies:
  uuid: ^4.0.0
```

2. **Get dependencies:**
```bash
flutter pub get
```

3. **Run tests:**
```bash
flutter test
```

4. **Build Android app:**
```bash
flutter build apk
```

5. **Test on device:**
- Requires Android device with ARCore support
- Install ARCore from Play Store
- Grant camera permissions

## Architecture Principles

1. **Offline-first**: Everything works without internet
2. **Edge computing**: All computation on device
3. **Zero dependencies**: No external APIs or services
4. **ARCore as ground truth**: World tracking is the foundation
5. **Pure mathematics**: Geometry engine is deterministic and fast
6. **Modular features**: Plug-and-play architecture

## Performance Targets

- **Geometry calculations**: < 16ms (60 FPS)
- **AR tracking**: 30-60 FPS
- **Point addition**: < 100ms end-to-end
- **Boundary validation**: < 50ms
- **Cold start**: < 3 seconds

## Support

For ARCore device compatibility:
https://developers.google.com/ar/devices

For architecture questions, see:
- [ARCHITECTURE.md](../ARCHITECTURE.md)
- [GEOMETRY_ENGINE.md](../GEOMETRY_ENGINE.md)
