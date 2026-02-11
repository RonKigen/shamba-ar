import 'geometry_engine.dart';

/// Represents a land boundary with measurement data
class Boundary {
  final String id;
  final String name;
  final List<Point3D> points;
  final DateTime createdAt;
  final double accuracyScore;
  final BoundaryType type;

  Boundary({
    required this.id,
    required this.name,
    required this.points,
    required this.createdAt,
    required this.accuracyScore,
    required this.type,
  });

  /// Get 2D projection of boundary points
  List<Point2D> get points2D => points.map((p) => p.toPoint2D()).toList();

  /// Calculate area using geometry engine
  double get area => GeometryEngine.calculatePolygonArea(points2D);

  /// Calculate perimeter using geometry engine
  double get perimeter => GeometryEngine.calculatePerimeter(points2D);

  /// Get area in acres
  double get areaInAcres => GeometryEngine.squareMetersToAcres(area);

  /// Get centroid
  Point2D get centroid => GeometryEngine.calculateCentroid(points2D);

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'points': points.map((p) => p.toJson()).toList(),
    'createdAt': createdAt.toIso8601String(),
    'accuracyScore': accuracyScore,
    'type': type.toString(),
  };

  factory Boundary.fromJson(Map<String, dynamic> json) {
    return Boundary(
      id: json['id'] as String,
      name: json['name'] as String,
      points: (json['points'] as List)
          .map((p) => Point3D.fromJson(p as Map<String, dynamic>))
          .toList(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      accuracyScore: json['accuracyScore'] as double,
      type: BoundaryType.values.firstWhere((e) => e.toString() == json['type']),
    );
  }
}

enum BoundaryType { measurement, claim, titleDeed, dispute }

/// Accuracy levels for GPS and AR tracking
enum AccuracyLevel { good, fair, poor, unknown }

/// Represents accuracy information
class AccuracyInfo {
  final AccuracyLevel level;
  final double horizontalAccuracy; // meters
  final double confidence; // 0.0 to 1.0

  const AccuracyInfo({
    required this.level,
    required this.horizontalAccuracy,
    required this.confidence,
  });

  String get description {
    switch (level) {
      case AccuracyLevel.good:
        return 'GPS Accuracy: Excellent';
      case AccuracyLevel.fair:
        return 'GPS Accuracy: Fair';
      case AccuracyLevel.poor:
        return 'GPS Accuracy: Poor';
      case AccuracyLevel.unknown:
        return 'GPS Accuracy: Unknown';
    }
  }

  static AccuracyLevel fromHorizontalAccuracy(double accuracy) {
    if (accuracy < 3.0) return AccuracyLevel.good;
    if (accuracy < 8.0) return AccuracyLevel.fair;
    return AccuracyLevel.poor;
  }
}

/// Represents a land plot with all associated data
class LandPlot {
  final String id;
  final String name;
  final Boundary boundary;
  final DateTime createdAt;
  final DateTime updatedAt;
  final Map<String, dynamic> metadata;

  LandPlot({
    required this.id,
    required this.name,
    required this.boundary,
    required this.createdAt,
    required this.updatedAt,
    this.metadata = const {},
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'boundary': boundary.toJson(),
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'metadata': metadata,
  };

  factory LandPlot.fromJson(Map<String, dynamic> json) {
    return LandPlot(
      id: json['id'] as String,
      name: json['name'] as String,
      boundary: Boundary.fromJson(json['boundary'] as Map<String, dynamic>),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      metadata: json['metadata'] as Map<String, dynamic>? ?? {},
    );
  }
}

/// Measurement session data
class MeasurementSession {
  final String id;
  final DateTime startedAt;
  final List<Point3D> points;
  final List<AccuracyInfo> accuracyHistory;
  final bool isActive;

  MeasurementSession({
    required this.id,
    required this.startedAt,
    this.points = const [],
    this.accuracyHistory = const [],
    this.isActive = true,
  });

  MeasurementSession addPoint(Point3D point, AccuracyInfo accuracy) {
    return MeasurementSession(
      id: id,
      startedAt: startedAt,
      points: [...points, point],
      accuracyHistory: [...accuracyHistory, accuracy],
      isActive: isActive,
    );
  }

  MeasurementSession removeLastPoint() {
    if (points.isEmpty) return this;

    return MeasurementSession(
      id: id,
      startedAt: startedAt,
      points: points.sublist(0, points.length - 1),
      accuracyHistory: accuracyHistory.sublist(0, accuracyHistory.length - 1),
      isActive: isActive,
    );
  }

  AccuracyInfo get currentAccuracy => accuracyHistory.isNotEmpty
      ? accuracyHistory.last
      : const AccuracyInfo(
          level: AccuracyLevel.unknown,
          horizontalAccuracy: 999,
          confidence: 0,
        );

  double get averageAccuracy {
    if (accuracyHistory.isEmpty) return 999;
    return accuracyHistory
            .map((a) => a.horizontalAccuracy)
            .reduce((a, b) => a + b) /
        accuracyHistory.length;
  }
}
