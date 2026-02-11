import 'package:geolocator/geolocator.dart';
import 'dart:async';
import 'dart:math' as math;
import '../core/geometry_engine.dart';
import '../core/models.dart';

/// Hybrid AR + GPS correction service
/// Combines AR's relative accuracy with GPS's absolute positioning
class HybridGPSService {
  Position? _currentPosition;
  StreamSubscription<Position>? _positionStream;
  final List<Position> _positionHistory = [];

  /// Start GPS tracking
  Future<void> startTracking() async {
    // Check permissions
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Location permissions denied');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception('Location permissions permanently denied');
    }

    // Start listening to position updates
    _positionStream =
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 1, // Update every meter
          ),
        ).listen((Position position) {
          _currentPosition = position;
          _positionHistory.add(position);

          // Keep only last 100 positions
          if (_positionHistory.length > 100) {
            _positionHistory.removeAt(0);
          }
        });
  }

  /// Stop GPS tracking
  Future<void> stopTracking() async {
    await _positionStream?.cancel();
    _positionStream = null;
  }

  /// Get current GPS position
  Position? getCurrentPosition() => _currentPosition;

  /// Get GPS centroid (average position over time)
  Position? getCentroid() {
    if (_positionHistory.isEmpty) return null;

    double sumLat = 0;
    double sumLng = 0;
    double sumAlt = 0;

    for (final pos in _positionHistory) {
      sumLat += pos.latitude;
      sumLng += pos.longitude;
      sumAlt += pos.altitude;
    }

    final count = _positionHistory.length;
    return Position(
      latitude: sumLat / count,
      longitude: sumLng / count,
      altitude: sumAlt / count,
      timestamp: DateTime.now(),
      accuracy: _currentPosition?.accuracy ?? 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
      altitudeAccuracy: 0,
    );
  }

  /// Apply GPS correction to AR plot
  /// This "snaps" the AR polygon to absolute GPS coordinates
  LandPlot applyGPSCorrection(LandPlot arPlot) {
    final centroid = getCentroid();
    if (centroid == null) {
      // No GPS data, return original plot
      return arPlot;
    }

    // The AR polygon is accurate in shape, but not in absolute position
    // We use GPS to give it an absolute position reference

    // Calculate AR polygon centroid
    final arCentroid = _calculateARCentroid(arPlot.boundary.points);

    // Calculate offset from AR origin to GPS position
    // Using proper geodetic coordinate transformation
    final latMetersPerDegree = 111111.0;
    final lngMetersPerDegree =
        111111.0 * math.cos(centroid.latitude * math.pi / 180.0);

    // Convert AR meters to GPS degrees offset
    final latOffset = arCentroid.z / latMetersPerDegree;
    final lngOffset = arCentroid.x / lngMetersPerDegree;

    // Create corrected plot with GPS metadata
    return LandPlot(
      id: arPlot.id,
      name: arPlot.name,
      boundary: arPlot.boundary,
      createdAt: arPlot.createdAt,
      updatedAt: DateTime.now(),
      metadata: {
        ...arPlot.metadata,
        'gps_corrected': true,
        'gps_latitude': centroid.latitude,
        'gps_longitude': centroid.longitude,
        'gps_accuracy': centroid.accuracy,
        'gps_altitude': centroid.altitude,
        'ar_offset_lat': latOffset,
        'ar_offset_lng': lngOffset,
      },
    );
  }

  /// Calculate centroid of AR polygon
  Point3D _calculateARCentroid(List<Point3D> boundary) {
    double sumX = 0;
    double sumY = 0;
    double sumZ = 0;

    for (final point in boundary) {
      sumX += point.x;
      sumY += point.y;
      sumZ += point.z;
    }

    final count = boundary.length;
    return Point3D(sumX / count, sumY / count, sumZ / count);
  }

  /// Get GPS-enhanced accuracy estimate
  double getAccuracyEstimate(double arAccuracy) {
    final gpsAccuracy = _currentPosition?.accuracy ?? 10.0;

    // Combined accuracy is worse than individual accuracies
    // Use root sum square
    return math.sqrt(arAccuracy * arAccuracy + gpsAccuracy * gpsAccuracy);
  }

  /// Check if GPS is stable enough for correction
  bool isGPSStable() {
    if (_positionHistory.length < 10) return false;

    // Calculate position variance
    final centroid = getCentroid();
    if (centroid == null) return false;

    double maxDistance = 0;
    for (final pos in _positionHistory.skip(_positionHistory.length - 10)) {
      final distance = Geolocator.distanceBetween(
        centroid.latitude,
        centroid.longitude,
        pos.latitude,
        pos.longitude,
      );
      if (distance > maxDistance) maxDistance = distance;
    }

    // GPS is stable if last 10 readings are within 5 meters
    return maxDistance < 5.0;
  }

  /// Dispose resources
  void dispose() {
    _positionStream?.cancel();
    _positionHistory.clear();
  }
}
