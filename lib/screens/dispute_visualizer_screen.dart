import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../core/models.dart';
import '../core/geometry_engine.dart';
import '../features/dispute_visualizer_module.dart';

/// Dispute Visualizer Screen - Analyzes and visualizes land boundary disputes
///
/// This screen compares your measured boundary against multiple neighbor claims
/// or title deeds to identify overlaps and recommend resolution actions.
///
/// **How to use:**
/// ```dart
/// // Create boundary claims from your data
/// final yourBoundary = Boundary(
///   id: 'your-plot',
///   name: 'Your Measurement',
///   points: [/* your 3D points */],
///   createdAt: DateTime.now(),
///   accuracyScore: 0.95,
///   type: BoundaryType.measurement,
/// );
///
/// final claims = [
///   BoundaryClaim(
///     claimant: 'Neighbor A',
///     boundary: neighborABoundary,
///     claimedAt: DateTime.now(),
///   ),
///   BoundaryClaim(
///     claimant: 'Title Deed',
///     boundary: titleDeedBoundary,
///     claimedAt: DateTime.now(),
///     supportingDocument: 'deed_123.pdf',
///   ),
/// ];
///
/// // Navigate with data
/// Navigator.pushNamed(
///   context,
///   '/dispute-visualizer',
///   arguments: {
///     'yourBoundary': yourBoundary,
///     'claims': claims,
///   },
/// );
/// ```
///
/// **Features:**
/// - Real-time boundary overlay visualization
/// - Automatic overlap area calculation
/// - Dispute severity classification (minor/moderate/serious/critical)
/// - AI-powered resolution recommendations
/// - Professional report export (shareable text file)
/// - Toggle visibility of individual boundaries
/// - No demo data - requires real boundary measurements
class DisputeVisualizerScreen extends StatefulWidget {
  const DisputeVisualizerScreen({super.key});

  @override
  State<DisputeVisualizerScreen> createState() =>
      _DisputeVisualizerScreenState();
}

class _DisputeVisualizerScreenState extends State<DisputeVisualizerScreen> {
  Boundary? _yourBoundary;
  List<BoundaryClaim> _claims = [];
  DisputeAnalysisResult? _analysisResult;
  bool _isExporting = false;

  final Map<String, bool> _boundaryVisibility = {'Your Measurement': true};

  final Map<String, Color> _boundaryColors = {
    'Your Measurement': AppTheme.primaryGreen,
  };

  final List<Color> _claimColors = [
    AppTheme.errorRed,
    AppTheme.warningYellow,
    AppTheme.infoBlue,
    Colors.purple,
    Colors.orange,
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadBoundaryData();
    });
  }

  void _loadBoundaryData() {
    // Get boundary data from navigation arguments
    final args = ModalRoute.of(context)?.settings.arguments;

    if (args is Map<String, dynamic>) {
      if (args['yourBoundary'] != null) {
        _yourBoundary = args['yourBoundary'] as Boundary;
      }
      if (args['claims'] != null) {
        _claims = args['claims'] as List<BoundaryClaim>;
      }
    }

    // Set up visibility and colors for claims
    for (int i = 0; i < _claims.length; i++) {
      final claim = _claims[i];
      _boundaryVisibility[claim.claimant] = true;
      _boundaryColors[claim.claimant] = _claimColors[i % _claimColors.length];
    }

    // Run analysis if we have data
    if (_yourBoundary != null && _claims.isNotEmpty) {
      setState(() {
        _analysisResult = DisputeVisualizerModule.analyzeDisputes(
          yourMeasurement: _yourBoundary!,
          otherClaims: _claims,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.softBeige,
      appBar: AppBar(title: const Text('Dispute Visualizer')),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Warning Banner
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.warningYellow.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.warningYellow, width: 2),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.warning_amber,
                          color: AppTheme.earthBrown,
                          size: 32,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Dispute Resolution Tool - Compare multiple boundary claims',
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(
                                  color: AppTheme.earthBrown,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'DISCLAIMER: This tool is for visualization only. NOT legal evidence. For legal disputes, consult a licensed surveyor and legal professional.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.earthBrown,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Boundary Overlay Visualization
              Text(
                'Boundary Overlay',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 12),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: CustomPaint(
                      painter: DisputeBoundaryPainter(
                        visibleBoundaries: _boundaryVisibility,
                        boundaryColors: _boundaryColors,
                        yourBoundary: _yourBoundary,
                        claims: _claims,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Legend & Toggles
              Text(
                'Boundary Layers',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 12),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    children: _boundaryVisibility.keys.map((key) {
                      return _BoundaryToggle(
                        label: key,
                        color: _boundaryColors[key]!,
                        isVisible: _boundaryVisibility[key]!,
                        onToggle: (value) {
                          setState(() {
                            _boundaryVisibility[key] = value;
                          });
                        },
                      );
                    }).toList(),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Overlap Analysis
              Text(
                'Overlap Analysis',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 12),

              if (_analysisResult == null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 48,
                          color: AppTheme.primaryGreen.withValues(alpha: 0.5),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No Dispute Data',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Import boundary claims to analyze overlaps',
                          style: Theme.of(context).textTheme.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ActionButton(
                          label: 'Import Claims',
                          icon: Icons.upload_file,
                          onPressed: _importClaims,
                        ),
                      ],
                    ),
                  ),
                )
              else
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        // Overall dispute summary
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _getDisputeLevelColor(
                              _analysisResult!.disputeLevel,
                            ).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                _getDisputeLevelIcon(
                                  _analysisResult!.disputeLevel,
                                ),
                                color: _getDisputeLevelColor(
                                  _analysisResult!.disputeLevel,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Dispute Level: ${_analysisResult!.disputeLevel.toString().split('.').last.toUpperCase()}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                    Text(
                                      'Total Disputed: ${_analysisResult!.totalDisputedArea.toStringAsFixed(1)} m²',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_analysisResult!.overlaps.isNotEmpty) ...[
                          const Divider(height: 24),
                          ...List.generate(_analysisResult!.overlaps.length, (
                            index,
                          ) {
                            final overlap = _analysisResult!.overlaps[index];
                            return Column(
                              children: [
                                if (index > 0) const Divider(height: 24),
                                _OverlapItem(
                                  claim1: 'Your Measurement',
                                  claim2: overlap.claimant,
                                  overlapArea: overlap.overlapArea,
                                  severity: overlap.severity,
                                  color:
                                      _boundaryColors[overlap.claimant] ??
                                      AppTheme.errorRed,
                                ),
                              ],
                            );
                          }),
                        ],
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 24),

              // Recommended Actions
              Text(
                'Recommended Actions',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 12),

              if (_analysisResult != null)
                ...DisputeVisualizerModule.getRecommendations(
                  _analysisResult!,
                ).map((recommendation) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: Icon(
                        Icons.check_circle_outline,
                        color: AppTheme.primaryGreen,
                      ),
                      title: Text(
                        recommendation,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  );
                })
              else ...[
                FeatureCard(
                  title: 'Schedule Mediation',
                  description: 'Find local land mediators and elders',
                  icon: Icons.people,
                  iconColor: AppTheme.infoBlue,
                  onTap: () {},
                ),
                FeatureCard(
                  title: 'Request Survey',
                  description: 'Contact licensed land surveyors',
                  icon: Icons.engineering,
                  iconColor: AppTheme.primaryGreen,
                  onTap: () {},
                ),
                FeatureCard(
                  title: 'Document Evidence',
                  description: 'Save all measurements and photos',
                  icon: Icons.camera_alt,
                  iconColor: AppTheme.earthBrown,
                  onTap: () {},
                ),
              ],

              const SizedBox(height: 24),

              // Legal Disclaimer
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.errorRed.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.errorRed, width: 1),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.gavel,
                          color: AppTheme.errorRed,
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Important Notice',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: AppTheme.errorRed,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'This tool is for visualization only. Land disputes must be '
                      'resolved through proper legal channels with licensed surveyors, '
                      'local authorities, and courts. Do not take unilateral action based '
                      'on this visualization.',
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: AppTheme.errorRed),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              ActionButton(
                label: _isExporting ? 'Exporting...' : 'Export Report',
                icon: _isExporting
                    ? Icons.hourglass_empty
                    : Icons.file_download,
                onPressed: _analysisResult != null && !_isExporting
                    ? () {
                        _exportReport();
                      }
                    : null,
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Color _getDisputeLevelColor(DisputeLevel level) {
    switch (level) {
      case DisputeLevel.noDispute:
        return AppTheme.successGreen;
      case DisputeLevel.minor:
        return AppTheme.warningYellow;
      case DisputeLevel.significant:
        return Colors.orange;
      case DisputeLevel.major:
        return AppTheme.errorRed;
    }
  }

  IconData _getDisputeLevelIcon(DisputeLevel level) {
    switch (level) {
      case DisputeLevel.noDispute:
        return Icons.check_circle;
      case DisputeLevel.minor:
        return Icons.info;
      case DisputeLevel.significant:
        return Icons.warning;
      case DisputeLevel.major:
        return Icons.error;
    }
  }

  Future<void> _importClaims() async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Import functionality coming soon. For now, navigate with boundary data.',
        ),
        duration: Duration(seconds: 3),
      ),
    );
  }

  Future<void> _exportReport() async {
    if (_analysisResult == null) return;

    setState(() {
      _isExporting = true;
    });

    try {
      // Generate text report
      final report = StringBuffer();
      report.writeln('='.padRight(60, '='));
      report.writeln('LAND BOUNDARY DISPUTE ANALYSIS REPORT');
      report.writeln('='.padRight(60, '='));
      report.writeln();
      report.writeln(
        'Generated: ${DateTime.now().toString().substring(0, 19)}',
      );
      report.writeln();

      report.writeln('-'.padRight(60, '-'));
      report.writeln('YOUR MEASUREMENT');
      report.writeln('-'.padRight(60, '-'));
      report.writeln('Area: ${_yourBoundary!.area.toStringAsFixed(2)} m\u00b2');
      report.writeln(
        'Perimeter: ${_yourBoundary!.perimeter.toStringAsFixed(2)} m',
      );
      report.writeln('Points: ${_yourBoundary!.points.length}');
      report.writeln(
        'Accuracy: ${(_yourBoundary!.accuracyScore * 100).toStringAsFixed(1)}%',
      );
      report.writeln();

      report.writeln('-'.padRight(60, '-'));
      report.writeln('DISPUTE ANALYSIS');
      report.writeln('-'.padRight(60, '-'));
      report.writeln(
        'Dispute Level: ${_analysisResult!.disputeLevel.toString().split('.').last.toUpperCase()}',
      );
      report.writeln(
        'Number of Overlaps: ${_analysisResult!.numberOfDisputes}',
      );
      report.writeln(
        'Total Disputed Area: ${_analysisResult!.totalDisputedArea.toStringAsFixed(2)} m\u00b2',
      );
      report.writeln();

      if (_analysisResult!.overlaps.isNotEmpty) {
        report.writeln('-'.padRight(60, '-'));
        report.writeln('OVERLAPS DETECTED');
        report.writeln('-'.padRight(60, '-'));
        for (int i = 0; i < _analysisResult!.overlaps.length; i++) {
          final overlap = _analysisResult!.overlaps[i];
          report.writeln();
          report.writeln('${i + 1}. Your Measurement vs ${overlap.claimant}');
          report.writeln(
            '   Overlap Area: ${overlap.overlapArea.toStringAsFixed(2)} m\u00b2',
          );
          report.writeln(
            '   Severity: ${overlap.severity.toString().split('.').last.toUpperCase()}',
          );
          report.writeln(
            '   Claim Area: ${overlap.boundary.area.toStringAsFixed(2)} m\u00b2',
          );
        }
        report.writeln();
      }

      report.writeln('-'.padRight(60, '-'));
      report.writeln('RECOMMENDED ACTIONS');
      report.writeln('-'.padRight(60, '-'));
      final recommendations = DisputeVisualizerModule.getRecommendations(
        _analysisResult!,
      );
      for (int i = 0; i < recommendations.length; i++) {
        report.writeln('${i + 1}. ${recommendations[i]}');
      }
      report.writeln();

      report.writeln('-'.padRight(60, '-'));
      report.writeln('LEGAL DISCLAIMER');
      report.writeln('-'.padRight(60, '-'));
      report.writeln(DisputeVisualizerModule.getLegalDisclaimer());
      report.writeln();
      report.writeln('='.padRight(60, '='));

      // Save to file
      final directory = await getApplicationDocumentsDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final file = File('${directory.path}/dispute_report_$timestamp.txt');
      await file.writeAsString(report.toString());

      // Share the report
      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'Land Boundary Dispute Report',
        text: 'Dispute analysis report generated by ShambaAR',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Report exported successfully!'),
            backgroundColor: AppTheme.successGreen,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Export failed: $e'),
            backgroundColor: AppTheme.errorRed,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isExporting = false;
        });
      }
    }
  }
}

class _BoundaryToggle extends StatelessWidget {
  final String label;
  final Color color;
  final bool isVisible;
  final ValueChanged<bool> onToggle;

  const _BoundaryToggle({
    required this.label,
    required this.color,
    required this.isVisible,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      title: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
          ),
        ],
      ),
      value: isVisible,
      onChanged: onToggle,
      activeTrackColor: AppTheme.primaryGreen,
    );
  }
}

class _OverlapItem extends StatelessWidget {
  final String claim1;
  final String claim2;
  final double overlapArea;
  final DisputeSeverity severity;
  final Color color;

  const _OverlapItem({
    required this.claim1,
    required this.claim2,
    required this.overlapArea,
    required this.severity,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final hasOverlap = overlapArea > 0;

    return Row(
      children: [
        Icon(
          hasOverlap ? Icons.warning : Icons.check_circle,
          color: color,
          size: 28,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$claim1 vs $claim2',
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                hasOverlap
                    ? 'Overlap: ${overlapArea.toStringAsFixed(1)} m² (${severity.toString().split('.').last.toUpperCase()})'
                    : 'No overlap detected',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class DisputeBoundaryPainter extends CustomPainter {
  final Map<String, bool> visibleBoundaries;
  final Map<String, Color> boundaryColors;
  final Boundary? yourBoundary;
  final List<BoundaryClaim> claims;

  DisputeBoundaryPainter({
    required this.visibleBoundaries,
    required this.boundaryColors,
    this.yourBoundary,
    required this.claims,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (yourBoundary == null) {
      // Draw placeholder message
      final textPainter = TextPainter(
        text: TextSpan(
          text: 'No boundary data',
          style: TextStyle(color: Colors.grey[600], fontSize: 16),
        ),
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(
          (size.width - textPainter.width) / 2,
          (size.height - textPainter.height) / 2,
        ),
      );
      return;
    }

    // Collect all boundaries to determine scale
    final allBoundaries = <Boundary>[yourBoundary!];
    for (final claim in claims) {
      allBoundaries.add(claim.boundary);
    }

    // Calculate bounding box for all boundaries
    double minX = double.infinity;
    double maxX = double.negativeInfinity;
    double minY = double.infinity;
    double maxY = double.negativeInfinity;

    for (final boundary in allBoundaries) {
      for (final point in boundary.points2D) {
        minX = math.min(minX, point.x);
        maxX = math.max(maxX, point.x);
        minY = math.min(minY, point.y);
        maxY = math.max(maxY, point.y);
      }
    }

    final dataWidth = maxX - minX;
    final dataHeight = maxY - minY;

    // Add 10% padding
    final padding = 0.1;
    final scale = math.min(
      (size.width * (1 - 2 * padding)) / dataWidth,
      (size.height * (1 - 2 * padding)) / dataHeight,
    );

    Point2D transformPoint(Point2D point) {
      // Flip Y axis (canvas Y increases downward)
      final x = (point.x - minX) * scale + (size.width * padding);
      final y =
          size.height - ((point.y - minY) * scale + (size.height * padding));
      return Point2D(x, y);
    }

    // Draw your measurement
    if (visibleBoundaries['Your Measurement'] == true) {
      final path = Path();
      final transformedPoints = yourBoundary!.points2D
          .map(transformPoint)
          .toList();

      if (transformedPoints.isNotEmpty) {
        path.moveTo(transformedPoints[0].x, transformedPoints[0].y);
        for (int i = 1; i < transformedPoints.length; i++) {
          path.lineTo(transformedPoints[i].x, transformedPoints[i].y);
        }
        path.close();

        final color = boundaryColors['Your Measurement']!;

        // Fill
        canvas.drawPath(
          path,
          Paint()
            ..color = color.withValues(alpha: 0.15)
            ..style = PaintingStyle.fill,
        );

        // Stroke
        canvas.drawPath(
          path,
          Paint()
            ..color = color
            ..strokeWidth = 3
            ..style = PaintingStyle.stroke,
        );
      }
    }

    // Draw other claims
    for (final claim in claims) {
      if (visibleBoundaries[claim.claimant] == true) {
        final path = Path();
        final transformedPoints = claim.boundary.points2D
            .map(transformPoint)
            .toList();

        if (transformedPoints.isNotEmpty) {
          path.moveTo(transformedPoints[0].x, transformedPoints[0].y);
          for (int i = 1; i < transformedPoints.length; i++) {
            path.lineTo(transformedPoints[i].x, transformedPoints[i].y);
          }
          path.close();

          final color = boundaryColors[claim.claimant]!;

          // Fill
          canvas.drawPath(
            path,
            Paint()
              ..color = color.withValues(alpha: 0.15)
              ..style = PaintingStyle.fill,
          );

          // Stroke
          canvas.drawPath(
            path,
            Paint()
              ..color = color
              ..strokeWidth = 3
              ..style = PaintingStyle.stroke,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(DisputeBoundaryPainter oldDelegate) {
    return oldDelegate.visibleBoundaries != visibleBoundaries ||
        oldDelegate.yourBoundary != yourBoundary ||
        oldDelegate.claims != claims;
  }
}
