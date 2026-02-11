import '../core/models.dart';
import '../core/geometry_engine.dart';

/// Dispute Visualizer Feature Module
/// Overlays and analyzes multiple boundary claims for dispute resolution
class DisputeVisualizerModule {
  /// Analyze disputes between multiple boundary claims
  static DisputeAnalysisResult analyzeDisputes({
    required Boundary yourMeasurement,
    required List<BoundaryClaim> otherClaims,
  }) {
    final overlaps = <DisputeOverlap>[];

    // Calculate overlaps with each claim
    for (final claim in otherClaims) {
      final overlapArea = GeometryEngine.calculateIntersectionArea(
        yourMeasurement.points2D,
        claim.boundary.points2D,
      );

      if (overlapArea > 0) {
        overlaps.add(
          DisputeOverlap(
            claimant: claim.claimant,
            boundary: claim.boundary,
            overlapArea: overlapArea,
            severity: _calculateSeverity(overlapArea, yourMeasurement.area),
          ),
        );
      }
    }

    // Calculate total disputed area
    final totalDisputedArea = overlaps.fold<double>(
      0,
      (sum, overlap) => sum + overlap.overlapArea,
    );

    // Determine overall dispute level
    final disputeLevel = _determineDisputeLevel(
      totalDisputedArea,
      yourMeasurement.area,
    );

    return DisputeAnalysisResult(
      yourBoundary: yourMeasurement,
      overlaps: overlaps,
      totalDisputedArea: totalDisputedArea,
      disputeLevel: disputeLevel,
      analyzedAt: DateTime.now(),
    );
  }

  /// Calculate severity of individual overlap
  static DisputeSeverity _calculateSeverity(
    double overlapArea,
    double totalArea,
  ) {
    final percentOverlap = (overlapArea / totalArea) * 100;

    if (percentOverlap < 5) return DisputeSeverity.minor;
    if (percentOverlap < 15) return DisputeSeverity.moderate;
    if (percentOverlap < 30) return DisputeSeverity.serious;
    return DisputeSeverity.critical;
  }

  /// Determine overall dispute level
  static DisputeLevel _determineDisputeLevel(
    double totalDisputed,
    double totalArea,
  ) {
    final percentDisputed = (totalDisputed / totalArea) * 100;

    if (percentDisputed == 0) return DisputeLevel.noDispute;
    if (percentDisputed < 10) return DisputeLevel.minor;
    if (percentDisputed < 25) return DisputeLevel.significant;
    return DisputeLevel.major;
  }

  /// Get recommendations based on dispute analysis
  static List<String> getRecommendations(DisputeAnalysisResult result) {
    final recommendations = <String>[];

    switch (result.disputeLevel) {
      case DisputeLevel.noDispute:
        recommendations.add('No boundary disputes detected');
        recommendations.add('Your measurements align with all claims');
        break;

      case DisputeLevel.minor:
        recommendations.add('Minor overlaps detected');
        recommendations.add('Consider informal mediation with neighbors');
        recommendations.add('Document all measurements and photos');
        break;

      case DisputeLevel.significant:
        recommendations.add('Significant boundary disputes detected');
        recommendations.add('Schedule mediation with village elders');
        recommendations.add('Request official land survey');
        recommendations.add('Gather all title deeds and historical documents');
        break;

      case DisputeLevel.major:
        recommendations.add('Major boundary disputes detected');
        recommendations.add('Immediate professional survey required');
        recommendations.add('Contact land registry office');
        recommendations.add('Consider legal consultation');
        recommendations.add('Do not proceed with construction or fencing');
        break;
    }

    return recommendations;
  }

  /// Get legal disclaimer for dispute resolution
  static String getLegalDisclaimer() {
    return 'This tool is for visualization only. Land disputes must be '
        'resolved through proper legal channels with licensed surveyors, '
        'local authorities, and courts. Do not take unilateral action based '
        'on this visualization.';
  }
}

/// Boundary claim from another party
class BoundaryClaim {
  final String claimant;
  final Boundary boundary;
  final DateTime claimedAt;
  final String? supportingDocument;

  const BoundaryClaim({
    required this.claimant,
    required this.boundary,
    required this.claimedAt,
    this.supportingDocument,
  });
}

/// Result of dispute analysis
class DisputeAnalysisResult {
  final Boundary yourBoundary;
  final List<DisputeOverlap> overlaps;
  final double totalDisputedArea;
  final DisputeLevel disputeLevel;
  final DateTime analyzedAt;

  const DisputeAnalysisResult({
    required this.yourBoundary,
    required this.overlaps,
    required this.totalDisputedArea,
    required this.disputeLevel,
    required this.analyzedAt,
  });

  bool get hasDisputes => overlaps.isNotEmpty;

  int get numberOfDisputes => overlaps.length;

  Map<String, dynamic> toJson() => {
    'yourBoundary': yourBoundary.toJson(),
    'overlaps': overlaps.map((o) => o.toJson()).toList(),
    'totalDisputedArea': totalDisputedArea,
    'disputeLevel': disputeLevel.toString(),
    'analyzedAt': analyzedAt.toIso8601String(),
  };
}

/// Individual dispute overlap
class DisputeOverlap {
  final String claimant;
  final Boundary boundary;
  final double overlapArea;
  final DisputeSeverity severity;

  const DisputeOverlap({
    required this.claimant,
    required this.boundary,
    required this.overlapArea,
    required this.severity,
  });

  Map<String, dynamic> toJson() => {
    'claimant': claimant,
    'boundary': boundary.toJson(),
    'overlapArea': overlapArea,
    'severity': severity.toString(),
  };
}

enum DisputeLevel { noDispute, minor, significant, major }

enum DisputeSeverity { minor, moderate, serious, critical }
