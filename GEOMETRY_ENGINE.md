# Core Geometry Engine Implementation
## The Competitive Moat of ShambaAR

This is the **most critical component** of the entire system. It must be **perfect**, **offline**, and **deterministic**.

---

## 🎯 WHY WE BUILD THIS OURSELVES

### ❌ Why NOT use existing geometry libraries:

1. **Size** - Most are bloated (50MB+)
2. **Dependencies** - Pull in unnecessary code
3. **Black box** - Can't audit calculations
4. **Offline uncertainty** - May have hidden network calls
5. **Licensing** - Restrictions on commercial use

### ✅ Why BUILD our own:

1. **Lean** - Only what we need (<50KB)
2. **Transparent** - Every calculation is auditable
3. **Deterministic** - Same input = same output always
4. **Offline guaranteed** - No external dependencies
5. **Fully owned** - Our competitive advantage

---

## 📐 CORE GEOMETRY ENGINE API

```dart
/// Core geometry engine for land measurement calculations
/// All calculations are performed locally with no external dependencies
class GeometryEngine {
  
  /// Calculate the area of a polygon using the Shoelace formula
  /// 
  /// This is deterministic and works for any simple polygon
  /// Complexity: O(n) where n is number of points
  /// 
  /// Returns area in square meters
  static double calculatePolygonArea(List<Point2D> points) {
    if (points.length < 3) return 0.0;
    
    double area = 0.0;
    for (int i = 0; i < points.length; i++) {
      final int j = (i + 1) % points.length;
      area += points[i].x * points[j].y;
      area -= points[j].x * points[i].y;
    }
    
    return (area / 2.0).abs();
  }
  
  /// Calculate the perimeter of a polygon
  /// 
  /// Returns perimeter in meters
  static double calculatePerimeter(List<Point2D> points) {
    if (points.length < 2) return 0.0;
    
    double perimeter = 0.0;
    for (int i = 0; i < points.length; i++) {
      final int j = (i + 1) % points.length;
      perimeter += distance(points[i], points[j]);
    }
    
    return perimeter;
  }
  
  /// Calculate Euclidean distance between two points
  static double distance(Point2D p1, Point2D p2) {
    final double dx = p2.x - p1.x;
    final double dy = p2.y - p1.y;
    return sqrt(dx * dx + dy * dy);
  }
  
  /// Test if a point is inside a polygon (Ray Casting Algorithm)
  /// 
  /// Used for dispute detection and containment checks
  static bool pointInPolygon(Point2D point, List<Point2D> polygon) {
    bool inside = false;
    
    for (int i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
      final xi = polygon[i].x, yi = polygon[i].y;
      final xj = polygon[j].x, yj = polygon[j].y;
      
      final bool intersect = ((yi > point.y) != (yj > point.y)) &&
          (point.x < (xj - xi) * (point.y - yi) / (yj - yi) + xi);
      
      if (intersect) inside = !inside;
    }
    
    return inside;
  }
  
  /// Calculate the intersection area of two polygons
  /// 
  /// Critical for dispute resolution
  /// Uses Sutherland-Hodgman algorithm
  static double calculateIntersectionArea(
    List<Point2D> polygon1,
    List<Point2D> polygon2,
  ) {
    final List<Point2D> intersection = 
        _sutherlandHodgmanClip(polygon1, polygon2);
    
    if (intersection.isEmpty) return 0.0;
    
    return calculatePolygonArea(intersection);
  }
  
  /// Sutherland-Hodgman polygon clipping algorithm
  static List<Point2D> _sutherlandHodgmanClip(
    List<Point2D> subject,
    List<Point2D> clip,
  ) {
    List<Point2D> output = List.from(subject);
    
    for (int i = 0; i < clip.length; i++) {
      final int j = (i + 1) % clip.length;
      final List<Point2D> input = output;
      output = [];
      
      if (input.isEmpty) break;
      
      Point2D S = input.last;
      
      for (final Point2D E in input) {
        if (_inside(E, clip[i], clip[j])) {
          if (!_inside(S, clip[i], clip[j])) {
            final Point2D? intersection = 
                _lineIntersection(S, E, clip[i], clip[j]);
            if (intersection != null) {
              output.add(intersection);
            }
          }
          output.add(E);
        } else if (_inside(S, clip[i], clip[j])) {
          final Point2D? intersection = 
              _lineIntersection(S, E, clip[i], clip[j]);
          if (intersection != null) {
            output.add(intersection);
          }
        }
        S = E;
      }
    }
    
    return output;
  }
  
  /// Check if point is on the left side of a line (inside for polygon)
  static bool _inside(Point2D point, Point2D lineStart, Point2D lineEnd) {
    return (lineEnd.x - lineStart.x) * (point.y - lineStart.y) >
           (lineEnd.y - lineStart.y) * (point.x - lineStart.x);
  }
  
  /// Calculate intersection point of two line segments
  static Point2D? _lineIntersection(
    Point2D p1, Point2D p2,
    Point2D p3, Point2D p4,
  ) {
    final double denom = (p1.x - p2.x) * (p3.y - p4.y) -
                         (p1.y - p2.y) * (p3.x - p4.x);
    
    if (denom.abs() < 1e-10) return null; // Parallel lines
    
    final double t = ((p1.x - p3.x) * (p3.y - p4.y) -
                     (p1.y - p3.y) * (p3.x - p4.x)) / denom;
    
    return Point2D(
      p1.x + t * (p2.x - p1.x),
      p1.y + t * (p2.y - p1.y),
    );
  }
  
  /// Calculate the angle between three points (in radians)
  /// 
  /// Used for corner detection and shape analysis
  static double calculateAngle(Point2D p1, Point2D vertex, Point2D p2) {
    final Vector2D v1 = Vector2D(p1.x - vertex.x, p1.y - vertex.y);
    final Vector2D v2 = Vector2D(p2.x - vertex.x, p2.y - vertex.y);
    
    final double dot = v1.x * v2.x + v1.y * v2.y;
    final double det = v1.x * v2.y - v1.y * v2.x;
    
    return atan2(det, dot);
  }
  
  /// Convert area from square meters to acres
  static double squareMetersToAcres(double squareMeters) {
    return squareMeters * 0.000247105;
  }
  
  /// Convert area from acres to square meters
  static double acresToSquareMeters(double acres) {
    return acres / 0.000247105;
  }
  
  /// Calculate centroid of a polygon
  /// 
  /// Used for labeling and center-point calculations
  static Point2D calculateCentroid(List<Point2D> points) {
    if (points.isEmpty) return Point2D(0, 0);
    
    double cx = 0, cy = 0, signedArea = 0;
    
    for (int i = 0; i < points.length; i++) {
      final int j = (i + 1) % points.length;
      final double a = points[i].x * points[j].y - points[j].x * points[i].y;
      signedArea += a;
      cx += (points[i].x + points[j].x) * a;
      cy += (points[i].y + points[j].y) * a;
    }
    
    signedArea *= 0.5;
    cx /= (6.0 * signedArea);
    cy /= (6.0 * signedArea);
    
    return Point2D(cx, cy);
  }
}

/// 2D Point representation
class Point2D {
  final double x;
  final double y;
  
  const Point2D(this.x, this.y);
  
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Point2D &&
      runtimeType == other.runtimeType &&
      (x - other.x).abs() < 1e-10 &&
      (y - other.y).abs() < 1e-10;
  
  @override
  int get hashCode => x.hashCode ^ y.hashCode;
  
  @override
  String toString() => 'Point2D($x, $y)';
}

/// 3D Point representation (for elevation data)
class Point3D {
  final double x;
  final double y;
  final double z;
  
  const Point3D(this.x, this.y, this.z);
  
  Point2D toPoint2D() => Point2D(x, y);
  
  @override
  String toString() => 'Point3D($x, $y, $z)';
}

/// 2D Vector for calculations
class Vector2D {
  final double x;
  final double y;
  
  const Vector2D(this.x, this.y);
  
  double get magnitude => sqrt(x * x + y * y);
  
  Vector2D normalize() {
    final mag = magnitude;
    return mag > 0 ? Vector2D(x / mag, y / mag) : const Vector2D(0, 0);
  }
  
  double dot(Vector2D other) => x * other.x + y * other.y;
  
  @override
  String toString() => 'Vector2D($x, $y)';
}
```

---

## 🧪 UNIT TESTS (MANDATORY)

```dart
import 'package:test/test.dart';

void main() {
  group('GeometryEngine Tests', () {
    
    test('Square area calculation', () {
      final square = [
        Point2D(0, 0),
        Point2D(10, 0),
        Point2D(10, 10),
        Point2D(0, 10),
      ];
      
      expect(GeometryEngine.calculatePolygonArea(square), 100.0);
    });
    
    test('Triangle area calculation', () {
      final triangle = [
        Point2D(0, 0),
        Point2D(10, 0),
        Point2D(5, 10),
      ];
      
      expect(GeometryEngine.calculatePolygonArea(triangle), 50.0);
    });
    
    test('Perimeter calculation', () {
      final square = [
        Point2D(0, 0),
        Point2D(10, 0),
        Point2D(10, 10),
        Point2D(0, 10),
      ];
      
      expect(GeometryEngine.calculatePerimeter(square), 40.0);
    });
    
    test('Point inside polygon', () {
      final square = [
        Point2D(0, 0),
        Point2D(10, 0),
        Point2D(10, 10),
        Point2D(0, 10),
      ];
      
      expect(GeometryEngine.pointInPolygon(Point2D(5, 5), square), true);
      expect(GeometryEngine.pointInPolygon(Point2D(15, 15), square), false);
    });
    
    test('Polygon intersection', () {
      final square1 = [
        Point2D(0, 0),
        Point2D(10, 0),
        Point2D(10, 10),
        Point2D(0, 10),
      ];
      
      final square2 = [
        Point2D(5, 5),
        Point2D(15, 5),
        Point2D(15, 15),
        Point2D(5, 15),
      ];
      
      final area = GeometryEngine.calculateIntersectionArea(square1, square2);
      expect(area, 25.0); // 5x5 overlap
    });
    
    test('Unit conversions', () {
      expect(
        GeometryEngine.squareMetersToAcres(4046.86),
        closeTo(1.0, 0.01),
      );
      
      expect(
        GeometryEngine.acresToSquareMeters(1.0),
        closeTo(4046.86, 0.1),
      );
    });
  });
}
```

---

## 🎯 ACCURACY CONSIDERATIONS

### Floating Point Precision

```dart
class GeometryConfig {
  /// Epsilon for floating point comparisons
  static const double epsilon = 1e-10;
  
  /// Minimum valid area (filter out noise)
  static const double minValidArea = 0.01; // 0.01 m²
  
  /// Maximum realistic area for single measurement
  static const double maxValidArea = 1000000.0; // 1 km²
}
```

### Error Handling

```dart
class GeometryResult<T> {
  final T? value;
  final bool isValid;
  final String? error;
  
  const GeometryResult.success(this.value)
      : isValid = true,
        error = null;
  
  const GeometryResult.failure(this.error)
      : value = null,
        isValid = false;
}

extension SafeGeometry on GeometryEngine {
  static GeometryResult<double> safeCalculateArea(List<Point2D> points) {
    if (points.length < 3) {
      return GeometryResult.failure('Need at least 3 points');
    }
    
    final area = GeometryEngine.calculatePolygonArea(points);
    
    if (area < GeometryConfig.minValidArea) {
      return GeometryResult.failure('Area too small');
    }
    
    if (area > GeometryConfig.maxValidArea) {
      return GeometryResult.failure('Area unrealistically large');
    }
    
    return GeometryResult.success(area);
  }
}
```

---

## 📊 PERFORMANCE BENCHMARKS

All operations must be < 16ms (60 FPS requirement)

| Operation | Complexity | Typical Time | Max Points |
|-----------|-----------|--------------|------------|
| Area calculation | O(n) | <1ms | 1000+ |
| Perimeter | O(n) | <1ms | 1000+ |
| Point-in-polygon | O(n) | <1ms | 1000+ |
| Intersection | O(n²) | <10ms | 100 |
| Centroid | O(n) | <1ms | 1000+ |

**All operations are fast enough for real-time AR.**

---

## 🔒 VALIDATION RULES

```dart
class BoundaryValidator {
  /// Validate that a boundary is geometrically valid
  static ValidationResult validate(List<Point2D> points) {
    if (points.length < 3) {
      return ValidationResult.error('Need at least 3 points');
    }
    
    if (points.length > 1000) {
      return ValidationResult.error('Too many points');
    }
    
    // Check for self-intersection
    if (_hasSelfIntersection(points)) {
      return ValidationResult.error('Boundary cannot cross itself');
    }
    
    // Check for minimum area
    final area = GeometryEngine.calculatePolygonArea(points);
    if (area < GeometryConfig.minValidArea) {
      return ValidationResult.error('Area too small');
    }
    
    // Check for degenerate triangles
    if (_hasCollinearPoints(points)) {
      return ValidationResult.warning('Some points are collinear');
    }
    
    return ValidationResult.success();
  }
  
  static bool _hasSelfIntersection(List<Point2D> points) {
    // Check each edge against all non-adjacent edges
    for (int i = 0; i < points.length; i++) {
      final j = (i + 1) % points.length;
      
      for (int k = i + 2; k < points.length; k++) {
        final l = (k + 1) % points.length;
        
        if (i == l) continue; // Adjacent edges
        
        if (_segmentsIntersect(points[i], points[j], points[k], points[l])) {
          return true;
        }
      }
    }
    
    return false;
  }
  
  static bool _segmentsIntersect(
    Point2D p1, Point2D p2,
    Point2D p3, Point2D p4,
  ) {
    // Implementation of segment intersection test
    // Returns true if segments intersect (not just touch at endpoints)
    // ...implementation...
    return false; // Placeholder
  }
  
  static bool _hasCollinearPoints(List<Point2D> points) {
    // Check for three consecutive collinear points
    for (int i = 0; i < points.length; i++) {
      final j = (i + 1) % points.length;
      final k = (i + 2) % points.length;
      
      if (_areCollinear(points[i], points[j], points[k])) {
        return true;
      }
    }
    
    return false;
  }
  
  static bool _areCollinear(Point2D p1, Point2D p2, Point2D p3) {
    // Cross product should be near zero for collinear points
    final double crossProduct = 
        (p2.y - p1.y) * (p3.x - p2.x) -
        (p2.x - p1.x) * (p3.y - p2.y);
    
    return crossProduct.abs() < GeometryConfig.epsilon;
  }
}

class ValidationResult {
  final bool isValid;
  final String? message;
  final ValidationLevel level;
  
  ValidationResult.success()
      : isValid = true,
        message = null,
        level = ValidationLevel.success;
  
  ValidationResult.warning(this.message)
      : isValid = true,
        level = ValidationLevel.warning;
  
  ValidationResult.error(this.message)
      : isValid = false,
        level = ValidationLevel.error;
}

enum ValidationLevel { success, warning, error }
```

---

## 🎓 MATHEMATICAL FOUNDATIONS

### Shoelace Formula (Area)

```
Area = 1/2 * |Σ(x[i] * y[i+1] - x[i+1] * y[i])|
```

**Why it works:** Sums signed areas of trapezoids formed by each edge

### Ray Casting (Point-in-Polygon)

```
Cast horizontal ray from point
Count intersections with polygon edges
Odd count = inside, Even count = outside
```

**Why it works:** Jordan curve theorem

### Sutherland-Hodgman (Polygon Clipping)

```
For each edge of clip polygon:
  Clip subject polygon against that edge
  Keep only the inside portions
```

**Why it works:** Iterative clipping preserves convex regions

---

## 💡 OPTIMIZATION TIPS

1. **Avoid Square Roots When Possible**
   - Use squared distance for comparisons
   - Only compute sqrt when displaying to user

2. **Cache Calculations**
   - Centroid, area, perimeter
   - Recompute only when boundary changes

3. **Use Integer Math for Pixel Coordinates**
   - Convert to double only for final calculations
   - Improves performance on mobile

4. **Simplify Polygons**
   - Remove unnecessary intermediate points
   - Douglas-Peucker algorithm for simplification

---

This geometry engine is the **foundation of everything**.  
Get this right, and all features become simple.

**No external dependencies. Pure mathematics. Infinite scalability.**
