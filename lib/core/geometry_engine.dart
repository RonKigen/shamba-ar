import 'dart:math';

/// Core geometry engine for land measurement calculations
/// All calculations are performed locally with no external dependencies
class GeometryEngine {
  /// Epsilon for floating point comparisons
  static const double epsilon = 1e-10;

  /// Minimum valid area (filter out noise)
  static const double minValidArea = 0.01; // 0.01 m²

  /// Maximum realistic area for single measurement
  static const double maxValidArea = 1000000.0; // 1 km²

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

      final bool intersect =
          ((yi > point.y) != (yj > point.y)) &&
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
    final List<Point2D> intersection = _sutherlandHodgmanClip(
      polygon1,
      polygon2,
    );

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

      Point2D s = input.last;

      for (final Point2D e in input) {
        if (_inside(e, clip[i], clip[j])) {
          if (!_inside(s, clip[i], clip[j])) {
            final Point2D? intersection = _lineIntersection(
              s,
              e,
              clip[i],
              clip[j],
            );
            if (intersection != null) {
              output.add(intersection);
            }
          }
          output.add(e);
        } else if (_inside(s, clip[i], clip[j])) {
          final Point2D? intersection = _lineIntersection(
            s,
            e,
            clip[i],
            clip[j],
          );
          if (intersection != null) {
            output.add(intersection);
          }
        }
        s = e;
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
    Point2D p1,
    Point2D p2,
    Point2D p3,
    Point2D p4,
  ) {
    final double denom =
        (p1.x - p2.x) * (p3.y - p4.y) - (p1.y - p2.y) * (p3.x - p4.x);

    if (denom.abs() < epsilon) return null; // Parallel lines

    final double t =
        ((p1.x - p3.x) * (p3.y - p4.y) - (p1.y - p3.y) * (p3.x - p4.x)) / denom;

    return Point2D(p1.x + t * (p2.x - p1.x), p1.y + t * (p2.y - p1.y));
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
    if (points.isEmpty) return const Point2D(0, 0);

    double cx = 0, cy = 0, signedArea = 0;

    for (int i = 0; i < points.length; i++) {
      final int j = (i + 1) % points.length;
      final double a = points[i].x * points[j].y - points[j].x * points[i].y;
      signedArea += a;
      cx += (points[i].x + points[j].x) * a;
      cy += (points[i].y + points[j].y) * a;
    }

    signedArea *= 0.5;
    if (signedArea.abs() < epsilon) return points[0];

    cx /= (6.0 * signedArea);
    cy /= (6.0 * signedArea);

    return Point2D(cx, cy);
  }

  /// Validate that a boundary is geometrically valid
  static ValidationResult validateBoundary(List<Point2D> points) {
    if (points.length < 3) {
      return ValidationResult.error('Need at least 3 points');
    }

    if (points.length > 1000) {
      return ValidationResult.error('Too many points');
    }

    // Check for minimum area
    final area = calculatePolygonArea(points);
    if (area < minValidArea) {
      return ValidationResult.error('Area too small');
    }

    if (area > maxValidArea) {
      return ValidationResult.error('Area unrealistically large');
    }

    // Check for self-intersection
    if (_hasSelfIntersection(points)) {
      return ValidationResult.error('Boundary cannot cross itself');
    }

    return ValidationResult.success();
  }

  /// Check if polygon has self-intersections
  static bool _hasSelfIntersection(List<Point2D> points) {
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

  /// Check if two line segments intersect
  static bool _segmentsIntersect(
    Point2D p1,
    Point2D p2,
    Point2D p3,
    Point2D p4,
  ) {
    final d1 = _direction(p3, p4, p1);
    final d2 = _direction(p3, p4, p2);
    final d3 = _direction(p1, p2, p3);
    final d4 = _direction(p1, p2, p4);

    if (((d1 > 0 && d2 < 0) || (d1 < 0 && d2 > 0)) &&
        ((d3 > 0 && d4 < 0) || (d3 < 0 && d4 > 0))) {
      return true;
    }

    return false;
  }

  /// Calculate direction for segment intersection test
  static double _direction(Point2D p1, Point2D p2, Point2D p3) {
    return (p3.x - p1.x) * (p2.y - p1.y) - (p2.x - p1.x) * (p3.y - p1.y);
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
          (x - other.x).abs() < GeometryEngine.epsilon &&
          (y - other.y).abs() < GeometryEngine.epsilon;

  @override
  int get hashCode => x.hashCode ^ y.hashCode;

  @override
  String toString() => 'Point2D($x, $y)';

  Map<String, dynamic> toJson() => {'x': x, 'y': y};

  factory Point2D.fromJson(Map<String, dynamic> json) {
    return Point2D(json['x'] as double, json['y'] as double);
  }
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

  Map<String, dynamic> toJson() => {'x': x, 'y': y, 'z': z};

  factory Point3D.fromJson(Map<String, dynamic> json) {
    return Point3D(
      json['x'] as double,
      json['y'] as double,
      json['z'] as double,
    );
  }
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

/// Validation result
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
