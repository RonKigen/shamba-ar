import '../core/models.dart';
import '../core/geometry_engine.dart';

/// Fence Calculator Feature Module
/// Calculates fencing materials and costs based on boundary measurements
class FenceCalculatorModule {
  /// Calculate fence materials and costs
  static FenceCalculationResult calculate({
    required Boundary boundary,
    required FenceSpecification spec,
  }) {
    final perimeter = boundary.perimeter;

    // Calculate number of posts needed
    final numberOfPosts = (perimeter / spec.postSpacing).ceil() + 1;

    // Calculate total wire length
    final totalWireLength = perimeter * spec.numberOfStrands;

    // Calculate costs
    final postsCost = numberOfPosts * spec.costPerPost;
    final wireCost = totalWireLength * spec.costPerMeterOfWire;
    final totalCost = postsCost + wireCost;

    // Calculate materials by section
    final sections = _calculateSections(boundary, spec.postSpacing);

    return FenceCalculationResult(
      perimeter: perimeter,
      numberOfPosts: numberOfPosts,
      totalWireLength: totalWireLength,
      postsCost: postsCost,
      wireCost: wireCost,
      totalCost: totalCost,
      sections: sections,
      specification: spec,
    );
  }

  /// Calculate fence sections for detailed planning
  static List<FenceSection> _calculateSections(
    Boundary boundary,
    double postSpacing,
  ) {
    final sections = <FenceSection>[];
    final points = boundary.points2D;

    for (int i = 0; i < points.length; i++) {
      final j = (i + 1) % points.length;
      final sectionLength = GeometryEngine.distance(points[i], points[j]);
      final postsInSection = (sectionLength / postSpacing).ceil() + 1;

      sections.add(
        FenceSection(
          startPoint: points[i],
          endPoint: points[j],
          length: sectionLength,
          numberOfPosts: postsInSection,
        ),
      );
    }

    return sections;
  }

  /// Get preset fence specifications (prices in USD)
  static List<FenceSpecification> getPresets() {
    return [
      FenceSpecification(
        name: 'Standard Barbed Wire',
        type: FenceType.barbedWire,
        postSpacing: 2.5,
        numberOfStrands: 5,
        costPerPost: 3.50, // USD
        costPerMeterOfWire: 1.20, // USD
      ),
      FenceSpecification(
        name: 'Heavy Duty Barbed Wire',
        type: FenceType.barbedWire,
        postSpacing: 2.0,
        numberOfStrands: 7,
        costPerPost: 4.00, // USD
        costPerMeterOfWire: 1.50, // USD
      ),
      FenceSpecification(
        name: 'Chain Link',
        type: FenceType.chainLink,
        postSpacing: 3.0,
        numberOfStrands: 1,
        costPerPost: 15.00, // USD
        costPerMeterOfWire: 12.00, // USD
      ),
      FenceSpecification(
        name: 'Wooden Posts',
        type: FenceType.wooden,
        postSpacing: 2.5,
        numberOfStrands: 4,
        costPerPost: 20.00, // USD
        costPerMeterOfWire: 5.00, // USD
      ),
      FenceSpecification(
        name: 'Electric Fence',
        type: FenceType.electric,
        postSpacing: 5.0,
        numberOfStrands: 3,
        costPerPost: 8.00, // USD
        costPerMeterOfWire: 5.00, // USD
      ),
    ];
  }
}

/// Fence specification parameters
class FenceSpecification {
  final String name;
  final FenceType type;
  final double postSpacing; // meters
  final int numberOfStrands;
  final double costPerPost; // currency
  final double costPerMeterOfWire; // currency

  const FenceSpecification({
    required this.name,
    required this.type,
    required this.postSpacing,
    required this.numberOfStrands,
    required this.costPerPost,
    required this.costPerMeterOfWire,
  });
}

enum FenceType { barbedWire, chainLink, wooden, electric }

/// Result of fence calculation
class FenceCalculationResult {
  final double perimeter;
  final int numberOfPosts;
  final double totalWireLength;
  final double postsCost;
  final double wireCost;
  final double totalCost;
  final List<FenceSection> sections;
  final FenceSpecification specification;

  const FenceCalculationResult({
    required this.perimeter,
    required this.numberOfPosts,
    required this.totalWireLength,
    required this.postsCost,
    required this.wireCost,
    required this.totalCost,
    required this.sections,
    required this.specification,
  });

  Map<String, dynamic> toJson() => {
    'perimeter': perimeter,
    'numberOfPosts': numberOfPosts,
    'totalWireLength': totalWireLength,
    'postsCost': postsCost,
    'wireCost': wireCost,
    'totalCost': totalCost,
    'sections': sections.map((s) => s.toJson()).toList(),
  };
}

/// Individual fence section
class FenceSection {
  final Point2D startPoint;
  final Point2D endPoint;
  final double length;
  final int numberOfPosts;

  const FenceSection({
    required this.startPoint,
    required this.endPoint,
    required this.length,
    required this.numberOfPosts,
  });

  Map<String, dynamic> toJson() => {
    'startPoint': startPoint.toJson(),
    'endPoint': endPoint.toJson(),
    'length': length,
    'numberOfPosts': numberOfPosts,
  };
}
