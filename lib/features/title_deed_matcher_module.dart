import '../core/models.dart';

/// Title Deed Matcher Feature Module
/// Compares measured boundaries with title deed specifications
class TitleDeedMatcherModule {
  /// Compare measured boundary with title deed area
  static TitleDeedMatchResult compareWithDeed({
    required Boundary measuredBoundary,
    required double titleDeedArea,
    String? titleDeedNumber,
  }) {
    final measuredArea = measuredBoundary.area;
    final difference = measuredArea - titleDeedArea;
    final percentDifference = (difference.abs() / titleDeedArea) * 100;

    // Determine match level
    final matchLevel = _determineMatchLevel(percentDifference);

    // Determine if there's extra or missing land
    final landStatus = difference > 0
        ? LandStatus.extraLand
        : difference < 0
        ? LandStatus.missingLand
        : LandStatus.exactMatch;

    return TitleDeedMatchResult(
      measuredArea: measuredArea,
      titleDeedArea: titleDeedArea,
      difference: difference.abs(),
      percentDifference: percentDifference,
      matchLevel: matchLevel,
      landStatus: landStatus,
      titleDeedNumber: titleDeedNumber,
      measuredAt: DateTime.now(),
    );
  }

  /// Determine match quality based on percentage difference
  static MatchLevel _determineMatchLevel(double percentDiff) {
    if (percentDiff < 2.0) return MatchLevel.excellent;
    if (percentDiff < 5.0) return MatchLevel.good;
    if (percentDiff < 10.0) return MatchLevel.fair;
    return MatchLevel.poor;
  }

  /// Get recommendation based on match result
  static String getRecommendation(TitleDeedMatchResult result) {
    switch (result.matchLevel) {
      case MatchLevel.excellent:
        return 'Excellent match! Measurements align well with title deed.';
      case MatchLevel.good:
        return 'Good match. Minor differences within acceptable range.';
      case MatchLevel.fair:
        return 'Fair match. Consider remeasuring for better accuracy.';
      case MatchLevel.poor:
        return 'Significant difference detected. Consult a licensed surveyor.';
    }
  }

  /// Get legal disclaimer
  static String getLegalDisclaimer() {
    return 'This comparison is for planning purposes only. '
        'For legal disputes or official verification, consult a '
        'licensed surveyor and land registry office.';
  }
}

/// Result of title deed comparison
class TitleDeedMatchResult {
  final double measuredArea;
  final double titleDeedArea;
  final double difference;
  final double percentDifference;
  final MatchLevel matchLevel;
  final LandStatus landStatus;
  final String? titleDeedNumber;
  final DateTime measuredAt;

  const TitleDeedMatchResult({
    required this.measuredArea,
    required this.titleDeedArea,
    required this.difference,
    required this.percentDifference,
    required this.matchLevel,
    required this.landStatus,
    this.titleDeedNumber,
    required this.measuredAt,
  });

  String get statusMessage {
    switch (landStatus) {
      case LandStatus.extraLand:
        return 'Extra Land Detected';
      case LandStatus.missingLand:
        return 'Missing Land Detected';
      case LandStatus.exactMatch:
        return 'Exact Match';
    }
  }

  Map<String, dynamic> toJson() => {
    'measuredArea': measuredArea,
    'titleDeedArea': titleDeedArea,
    'difference': difference,
    'percentDifference': percentDifference,
    'matchLevel': matchLevel.toString(),
    'landStatus': landStatus.toString(),
    'titleDeedNumber': titleDeedNumber,
    'measuredAt': measuredAt.toIso8601String(),
  };
}

enum MatchLevel {
  excellent, // < 2% difference
  good, // < 5% difference
  fair, // < 10% difference
  poor, // >= 10% difference
}

enum LandStatus { extraLand, missingLand, exactMatch }
