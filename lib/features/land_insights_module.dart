import 'dart:math';
import '../core/models.dart';
import '../core/geometry_engine.dart';

/// Land Insights Feature Module
/// Provides analysis of land characteristics, terrain, and recommendations
class LandInsightsModule {
  /// Generate comprehensive land insights
  static LandInsightsResult generateInsights({
    required Boundary boundary,
    List<Point3D>? elevationData,
  }) {
    // Calculate terrain analysis
    final terrainAnalysis = _analyzeSlope(boundary.points, elevationData);

    // Calculate land quality score
    final qualityScore = _calculateQualityScore(terrainAnalysis, boundary.area);

    // Get crop recommendations
    final cropRecommendations = _getCropRecommendations(
      terrainAnalysis,
      boundary.area,
    );

    // Estimate valuation
    final valuation = _estimateValuation(
      boundary.area,
      terrainAnalysis,
      qualityScore,
    );

    return LandInsightsResult(
      boundary: boundary,
      terrainAnalysis: terrainAnalysis,
      qualityScore: qualityScore,
      cropRecommendations: cropRecommendations,
      valuation: valuation,
      generatedAt: DateTime.now(),
    );
  }

  /// Analyze terrain slope
  static TerrainAnalysis _analyzeSlope(
    List<Point3D> points,
    List<Point3D>? elevationData,
  ) {
    if (elevationData == null || elevationData.length < 3) {
      // Default flat terrain if no elevation data
      return const TerrainAnalysis(
        averageSlope: 0.0,
        maxSlope: 0.0,
        slopeDistribution: {
          SlopeCategory.flat: 1.0,
          SlopeCategory.gentle: 0.0,
          SlopeCategory.moderate: 0.0,
          SlopeCategory.steep: 0.0,
        },
        floodRisk: FloodRisk.low,
      );
    }

    // Calculate slopes between adjacent points
    final slopes = <double>[];
    for (int i = 0; i < elevationData.length - 1; i++) {
      final p1 = elevationData[i];
      final p2 = elevationData[i + 1];

      final horizontalDist = sqrt(pow(p2.x - p1.x, 2) + pow(p2.y - p1.y, 2));
      final verticalDist = (p2.z - p1.z).abs();

      if (horizontalDist > 0) {
        final slopeDegrees = atan(verticalDist / horizontalDist) * 180 / pi;
        slopes.add(slopeDegrees);
      }
    }

    if (slopes.isEmpty) {
      return const TerrainAnalysis(
        averageSlope: 0.0,
        maxSlope: 0.0,
        slopeDistribution: {
          SlopeCategory.flat: 1.0,
          SlopeCategory.gentle: 0.0,
          SlopeCategory.moderate: 0.0,
          SlopeCategory.steep: 0.0,
        },
        floodRisk: FloodRisk.low,
      );
    }

    final avgSlope = slopes.reduce((a, b) => a + b) / slopes.length;
    final maxSlope = slopes.reduce(max);

    // Calculate slope distribution
    final distribution = <SlopeCategory, double>{};
    for (final category in SlopeCategory.values) {
      final count = slopes
          .where((s) => _getSlopeCategory(s) == category)
          .length;
      distribution[category] = count / slopes.length;
    }

    // Determine flood risk based on elevation variance
    final elevations = elevationData.map((p) => p.z).toList();
    final minElev = elevations.reduce(min);
    final maxElev = elevations.reduce(max);
    final elevationRange = maxElev - minElev;

    final floodRisk = elevationRange < 2.0
        ? FloodRisk.high
        : elevationRange < 5.0
        ? FloodRisk.moderate
        : FloodRisk.low;

    return TerrainAnalysis(
      averageSlope: avgSlope,
      maxSlope: maxSlope,
      slopeDistribution: distribution,
      floodRisk: floodRisk,
    );
  }

  /// Categorize slope angle
  static SlopeCategory _getSlopeCategory(double slopeDegrees) {
    if (slopeDegrees < 5) return SlopeCategory.flat;
    if (slopeDegrees < 15) return SlopeCategory.gentle;
    if (slopeDegrees < 30) return SlopeCategory.moderate;
    return SlopeCategory.steep;
  }

  /// Calculate overall land quality score (0-100)
  static double _calculateQualityScore(TerrainAnalysis terrain, double area) {
    double score = 100.0;

    // Penalize based on slope
    score -= terrain.averageSlope * 2.0;

    // Penalize based on flood risk
    switch (terrain.floodRisk) {
      case FloodRisk.high:
        score -= 30;
        break;
      case FloodRisk.moderate:
        score -= 15;
        break;
      case FloodRisk.low:
        break;
    }

    // Bonus for optimal area
    if (area >= 1000 && area <= 10000) {
      score += 10;
    }

    return score.clamp(0, 100);
  }

  /// Get crop recommendations
  static List<CropRecommendation> _getCropRecommendations(
    TerrainAnalysis terrain,
    double area,
  ) {
    final recommendations = <CropRecommendation>[];

    // Recommendations based on slope
    if (terrain.averageSlope < 5) {
      recommendations.add(
        const CropRecommendation(
          crop: 'Maize',
          suitability: CropSuitability.excellent,
          reason: 'Flat terrain ideal for maize cultivation',
        ),
      );
      recommendations.add(
        const CropRecommendation(
          crop: 'Beans',
          suitability: CropSuitability.excellent,
          reason: 'Well-suited for legumes',
        ),
      );
      recommendations.add(
        const CropRecommendation(
          crop: 'Vegetables',
          suitability: CropSuitability.good,
          reason: 'Good for variety of vegetables',
        ),
      );
    } else if (terrain.averageSlope < 15) {
      recommendations.add(
        const CropRecommendation(
          crop: 'Coffee',
          suitability: CropSuitability.excellent,
          reason: 'Gentle slope perfect for coffee',
        ),
      );
      recommendations.add(
        const CropRecommendation(
          crop: 'Tea',
          suitability: CropSuitability.good,
          reason: 'Suitable for tea plantations',
        ),
      );
    } else {
      recommendations.add(
        const CropRecommendation(
          crop: 'Tree Crops',
          suitability: CropSuitability.good,
          reason: 'Steep slopes good for forestry',
        ),
      );
    }

    return recommendations;
  }

  /// Estimate land valuation
  static LandValuation _estimateValuation(
    double area,
    TerrainAnalysis terrain,
    double qualityScore,
  ) {
    // Base price per m² (example values in KES)
    double basePricePerM2 = 10000.0;

    // Adjust based on quality score
    final qualityMultiplier = qualityScore / 100.0;
    basePricePerM2 *= qualityMultiplier;

    // Adjust based on flood risk
    switch (terrain.floodRisk) {
      case FloodRisk.high:
        basePricePerM2 *= 0.7; // 30% penalty
        break;
      case FloodRisk.moderate:
        basePricePerM2 *= 0.85; // 15% penalty
        break;
      case FloodRisk.low:
        basePricePerM2 *= 1.1; // 10% bonus
        break;
    }

    final totalEstimate = area * basePricePerM2;

    return LandValuation(
      pricePerSquareMeter: basePricePerM2,
      totalEstimate: totalEstimate,
      confidence: 0.7, // 70% confidence
      factors: _getValuationFactors(terrain),
    );
  }

  /// Get valuation factors
  static List<String> _getValuationFactors(TerrainAnalysis terrain) {
    final factors = <String>[];

    if (terrain.averageSlope < 5) {
      factors.add('Flat terrain (positive)');
    } else if (terrain.averageSlope > 20) {
      factors.add('Steep terrain (negative)');
    }

    factors.add('Flood risk: ${terrain.floodRisk.toString().split('.').last}');

    return factors;
  }
}

/// Terrain analysis result
class TerrainAnalysis {
  final double averageSlope; // degrees
  final double maxSlope; // degrees
  final Map<SlopeCategory, double> slopeDistribution; // percentage
  final FloodRisk floodRisk;

  const TerrainAnalysis({
    required this.averageSlope,
    required this.maxSlope,
    required this.slopeDistribution,
    required this.floodRisk,
  });

  String get slopeDescription {
    if (averageSlope < 5) return 'Gentle Slope';
    if (averageSlope < 15) return 'Moderate Slope';
    if (averageSlope < 30) return 'Steep Slope';
    return 'Very Steep';
  }
}

enum SlopeCategory {
  flat, // < 5°
  gentle, // 5-15°
  moderate, // 15-30°
  steep, // > 30°
}

enum FloodRisk { low, moderate, high }

/// Crop recommendation
class CropRecommendation {
  final String crop;
  final CropSuitability suitability;
  final String reason;

  const CropRecommendation({
    required this.crop,
    required this.suitability,
    required this.reason,
  });
}

enum CropSuitability { excellent, good, fair, poor }

/// Land valuation estimate
class LandValuation {
  final double pricePerSquareMeter;
  final double totalEstimate;
  final double confidence; // 0.0 to 1.0
  final List<String> factors;

  const LandValuation({
    required this.pricePerSquareMeter,
    required this.totalEstimate,
    required this.confidence,
    required this.factors,
  });
}

/// Complete land insights result
class LandInsightsResult {
  final Boundary boundary;
  final TerrainAnalysis terrainAnalysis;
  final double qualityScore;
  final List<CropRecommendation> cropRecommendations;
  final LandValuation valuation;
  final DateTime generatedAt;

  const LandInsightsResult({
    required this.boundary,
    required this.terrainAnalysis,
    required this.qualityScore,
    required this.cropRecommendations,
    required this.valuation,
    required this.generatedAt,
  });
}
