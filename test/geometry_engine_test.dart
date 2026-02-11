import 'package:flutter_test/flutter_test.dart';
import 'package:shamba_ar/core/geometry_engine.dart';

void main() {
  group('GeometryEngine', () {
    test('calculatePolygonArea - Square', () {
      final square = [
        const Point2D(0, 0),
        const Point2D(10, 0),
        const Point2D(10, 10),
        const Point2D(0, 10),
      ];

      final area = GeometryEngine.calculatePolygonArea(square);
      expect(area, equals(100.0));
    });

    test('calculatePolygonArea - Triangle', () {
      final triangle = [
        const Point2D(0, 0),
        const Point2D(10, 0),
        const Point2D(5, 10),
      ];

      final area = GeometryEngine.calculatePolygonArea(triangle);
      expect(area, equals(50.0));
    });

    test('calculatePerimeter - Square', () {
      final square = [
        const Point2D(0, 0),
        const Point2D(10, 0),
        const Point2D(10, 10),
        const Point2D(0, 10),
      ];

      final perimeter = GeometryEngine.calculatePerimeter(square);
      expect(perimeter, equals(40.0));
    });

    test('pointInPolygon - Point inside', () {
      final square = [
        const Point2D(0, 0),
        const Point2D(10, 0),
        const Point2D(10, 10),
        const Point2D(0, 10),
      ];

      final pointInside = const Point2D(5, 5);
      expect(GeometryEngine.pointInPolygon(pointInside, square), isTrue);
    });

    test('pointInPolygon - Point outside', () {
      final square = [
        const Point2D(0, 0),
        const Point2D(10, 0),
        const Point2D(10, 10),
        const Point2D(0, 10),
      ];

      final pointOutside = const Point2D(15, 15);
      expect(GeometryEngine.pointInPolygon(pointOutside, square), isFalse);
    });

    test('calculateIntersectionArea - Overlapping squares', () {
      final square1 = [
        const Point2D(0, 0),
        const Point2D(10, 0),
        const Point2D(10, 10),
        const Point2D(0, 10),
      ];

      final square2 = [
        const Point2D(5, 5),
        const Point2D(15, 5),
        const Point2D(15, 15),
        const Point2D(5, 15),
      ];

      final intersection = GeometryEngine.calculateIntersectionArea(
        square1,
        square2,
      );

      expect(intersection, closeTo(25.0, 0.1));
    });

    test('squareMetersToAcres', () {
      final acres = GeometryEngine.squareMetersToAcres(4046.86);
      expect(acres, closeTo(1.0, 0.01));
    });

    test('acresToSquareMeters', () {
      final sqm = GeometryEngine.acresToSquareMeters(1.0);
      expect(sqm, closeTo(4046.86, 1.0));
    });

    test('calculateCentroid - Square', () {
      final square = [
        const Point2D(0, 0),
        const Point2D(10, 0),
        const Point2D(10, 10),
        const Point2D(0, 10),
      ];

      final centroid = GeometryEngine.calculateCentroid(square);
      expect(centroid.x, closeTo(5.0, 0.1));
      expect(centroid.y, closeTo(5.0, 0.1));
    });

    test('validateBoundary - Valid polygon', () {
      final validPolygon = [
        const Point2D(0, 0),
        const Point2D(10, 0),
        const Point2D(10, 10),
        const Point2D(0, 10),
      ];

      final result = GeometryEngine.validateBoundary(validPolygon);
      expect(result.isValid, isTrue);
    });

    test('validateBoundary - Too few points', () {
      final invalidPolygon = [const Point2D(0, 0), const Point2D(10, 0)];

      final result = GeometryEngine.validateBoundary(invalidPolygon);
      expect(result.isValid, isFalse);
    });

    test('validateBoundary - Self-intersecting', () {
      final selfIntersecting = [
        const Point2D(0, 0),
        const Point2D(10, 10),
        const Point2D(10, 0),
        const Point2D(0, 10),
      ];

      final result = GeometryEngine.validateBoundary(selfIntersecting);
      expect(result.isValid, isFalse);
    });

    test('distance - Pythagoras', () {
      final p1 = const Point2D(0, 0);
      final p2 = const Point2D(3, 4);

      final dist = GeometryEngine.distance(p1, p2);
      expect(dist, equals(5.0));
    });
  });
}
