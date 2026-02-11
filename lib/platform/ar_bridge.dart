import 'dart:async';
import 'package:flutter/services.dart';
import '../core/models.dart';
import '../core/geometry_engine.dart';

/// Platform bridge for ARCore native integration
/// Handles communication between Flutter UI and native Android ARCore
class ARBridge {
  static const MethodChannel _channel = MethodChannel('com.shamba.ar/arcore');
  static const EventChannel _eventChannel = EventChannel(
    'com.shamba.ar/arcore/events',
  );

  static Stream<AREvent>? _eventStream;

  /// Initialize ARCore session
  static Future<ARSessionResult> initializeAR() async {
    try {
      final result = await _channel.invokeMethod<Map>('initializeAR');

      if (result == null) {
        return ARSessionResult.error('Failed to initialize AR');
      }

      return ARSessionResult.success(
        sessionId: result['sessionId'] as String,
        isSupported: result['isSupported'] as bool,
      );
    } on PlatformException catch (e) {
      return ARSessionResult.error(e.message ?? 'Platform error');
    }
  }

  /// Start AR tracking
  static Future<bool> startTracking() async {
    try {
      final success = await _channel.invokeMethod<bool>('startTracking');
      return success ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// Stop AR tracking
  static Future<void> stopTracking() async {
    try {
      await _channel.invokeMethod('stopTracking');
    } on PlatformException {
      // Ignore errors on stop
    }
  }

  /// Add a point at current camera position
  static Future<ARPointResult> addPoint() async {
    try {
      final result = await _channel.invokeMethod<Map>('addPoint');

      if (result == null) {
        return ARPointResult.error('Failed to add point');
      }

      final point = Point3D(
        result['x'] as double,
        result['y'] as double,
        result['z'] as double,
      );

      final accuracy = AccuracyInfo(
        level: AccuracyLevel.values[result['accuracyLevel'] as int],
        horizontalAccuracy: result['horizontalAccuracy'] as double,
        confidence: result['confidence'] as double,
      );

      return ARPointResult.success(point: point, accuracy: accuracy);
    } on PlatformException catch (e) {
      return ARPointResult.error(e.message ?? 'Failed to add point');
    }
  }

  /// Remove last added point
  static Future<bool> removeLastPoint() async {
    try {
      final success = await _channel.invokeMethod<bool>('removeLastPoint');
      return success ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// Get current tracking state with detailed failure reason
  /// Returns Map with keys: state (int), failureReason (String), message (String)
  static Future<dynamic> getTrackingState() async {
    try {
      final result = await _channel.invokeMethod('getTrackingState');

      // New format returns Map with state, failureReason, and message
      if (result is Map) {
        return result;
      }

      // Fallback for old format (just an int)
      return result ?? 0;
    } on PlatformException {
      return {
        'state': TrackingState.notTracking.index,
        'failureReason': 'ERROR',
        'message': 'Error getting tracking state',
      };
    }
  }

  /// Get current plane detection state
  static Future<PlaneDetectionInfo> getPlaneDetection() async {
    try {
      final result = await _channel.invokeMethod<Map>('getPlaneDetection');

      if (result == null) {
        return const PlaneDetectionInfo(
          planesDetected: 0,
          largestPlaneArea: 0,
          isGroundPlaneDetected: false,
        );
      }

      return PlaneDetectionInfo(
        planesDetected: result['planesDetected'] as int,
        largestPlaneArea: result['largestPlaneArea'] as double,
        isGroundPlaneDetected: result['isGroundPlaneDetected'] as bool,
      );
    } on PlatformException {
      return const PlaneDetectionInfo(
        planesDetected: 0,
        largestPlaneArea: 0,
        isGroundPlaneDetected: false,
      );
    }
  }

  /// Calibrate AR system
  static Future<bool> calibrate() async {
    try {
      final success = await _channel.invokeMethod<bool>('calibrate');
      return success ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// Set ground reference plane
  static Future<bool> setGroundReference() async {
    try {
      final success = await _channel.invokeMethod<bool>('setGroundReference');
      return success ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// Get all collected AR points
  static Future<List<Point3D>> getCollectedPoints() async {
    try {
      final result = await _channel.invokeMethod<Map>('getCollectedPoints');
      if (result == null) return [];

      final pointsList = result['points'] as List;
      return pointsList.map((p) {
        final point = p as Map;
        return Point3D(
          point['x'] as double,
          point['y'] as double,
          point['z'] as double,
        );
      }).toList();
    } on PlatformException {
      return [];
    }
  }

  /// Get projected 2D screen coordinates for all AR anchors
  /// Critical for CustomPainter ribbon rendering
  static Future<ProjectedPointsResult> getProjectedPoints(
    double screenWidth,
    double screenHeight,
  ) async {
    try {
      final result = await _channel.invokeMethod<Map>('getProjectedPoints', {
        'screenWidth': screenWidth,
        'screenHeight': screenHeight,
      });

      if (result == null) {
        return ProjectedPointsResult.empty();
      }

      final pointsList = result['points'] as List;
      final projectedPoints = pointsList.map((p) {
        final point = p as Map;
        return ProjectedPoint(
          index: point['index'] as int,
          screenX: point['screenX'] as double,
          screenY: point['screenY'] as double,
          distance: point['distance'] as double,
          visible: point['visible'] as bool,
          worldX: point['worldX'] as double,
          worldY: point['worldY'] as double,
          worldZ: point['worldZ'] as double,
        );
      }).toList();

      return ProjectedPointsResult(
        points: projectedPoints,
        tracking: result['tracking'] as bool,
      );
    } on PlatformException {
      return ProjectedPointsResult.empty();
    }
  }

  /// Get current camera center position (for ghost line)
  static Future<Point3D?> getCameraPosition() async {
    try {
      final result = await _channel.invokeMethod<Map>('getCameraPosition');
      if (result == null) return null;

      return Point3D(
        result['x'] as double,
        result['y'] as double,
        result['z'] as double,
      );
    } on PlatformException {
      return null;
    }
  }

  /// Get AR event stream
  static Stream<AREvent> get events {
    _eventStream ??= _eventChannel.receiveBroadcastStream().map((event) {
      final map = event as Map;
      final type = AREventType.values[map['type'] as int];

      return AREvent(
        type: type,
        data: map['data'] as Map?,
        timestamp: DateTime.now(),
      );
    });

    return _eventStream!;
  }

  /// Dispose AR session
  static Future<void> dispose() async {
    try {
      await _channel.invokeMethod('dispose');
    } on PlatformException {
      // Ignore errors on dispose
    }
  }
}

/// AR session initialization result
class ARSessionResult {
  final bool success;
  final String? sessionId;
  final bool isSupported;
  final String? error;

  ARSessionResult.success({required this.sessionId, required this.isSupported})
    : success = true,
      error = null;

  ARSessionResult.error(this.error)
    : success = false,
      sessionId = null,
      isSupported = false;
}

/// AR point addition result
class ARPointResult {
  final bool success;
  final Point3D? point;
  final AccuracyInfo? accuracy;
  final String? error;

  ARPointResult.success({required this.point, required this.accuracy})
    : success = true,
      error = null;

  ARPointResult.error(this.error)
    : success = false,
      point = null,
      accuracy = null;
}

/// Tracking state enum
enum TrackingState { notTracking, limitedTracking, normalTracking }

/// Plane detection information
class PlaneDetectionInfo {
  final int planesDetected;
  final double largestPlaneArea;
  final bool isGroundPlaneDetected;

  const PlaneDetectionInfo({
    required this.planesDetected,
    required this.largestPlaneArea,
    required this.isGroundPlaneDetected,
  });
}

/// AR event from native side
class AREvent {
  final AREventType type;
  final Map? data;
  final DateTime timestamp;

  const AREvent({required this.type, this.data, required this.timestamp});
}

enum AREventType {
  trackingStateChanged,
  planeDetected,
  planeUpdated,
  anchorAdded,
  accuracyChanged,
  driftDetected, // NEW: Coordinate drift detection for outdoor stability
  groundReferenceSet, // Ground reference plane set
  error,
}

/// Projected 2D screen point from 3D AR anchor
class ProjectedPoint {
  final int index;
  final double screenX;
  final double screenY;
  final double
  distance; // Distance from camera (for depth-based ribbon thickness)
  final bool visible; // Is point visible on screen?
  final double worldX;
  final double worldY;
  final double worldZ;

  const ProjectedPoint({
    required this.index,
    required this.screenX,
    required this.screenY,
    required this.distance,
    required this.visible,
    required this.worldX,
    required this.worldY,
    required this.worldZ,
  });
}

/// Result from getProjectedPoints
class ProjectedPointsResult {
  final List<ProjectedPoint> points;
  final bool tracking;

  const ProjectedPointsResult({required this.points, required this.tracking});

  factory ProjectedPointsResult.empty() {
    return const ProjectedPointsResult(points: [], tracking: false);
  }
}
