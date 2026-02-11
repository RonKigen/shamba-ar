import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../core/models.dart';

class MeasurementResultsScreen extends StatelessWidget {
  const MeasurementResultsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Get data from navigation arguments - can be Boundary or LandPlot
    final dynamic args = ModalRoute.of(context)?.settings.arguments;

    // Extract boundary from either Boundary or LandPlot
    final Boundary? boundary = args is Boundary
        ? args
        : args is LandPlot
        ? args.boundary
        : null;

    // If no boundary data, show error screen
    if (boundary == null) {
      return Scaffold(
        backgroundColor: AppTheme.softBeige,
        appBar: AppBar(title: const Text('Measurement Results')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 64, color: AppTheme.errorRed),
                const SizedBox(height: 16),
                Text(
                  'No Measurement Data',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.earthBrown,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Please complete an AR measurement to see results.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pushReplacementNamed(context, '/ar-camera');
                  },
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Start AR Measurement'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Use ONLY real boundary data from ARCore
    final area = boundary.area;
    final perimeter = boundary.perimeter;
    final corners = boundary.points.length;
    final acres = boundary.areaInAcres;
    final accuracy = boundary.accuracyScore;
    final name = boundary.name;

    return Scaffold(
      backgroundColor: AppTheme.softBeige,
      appBar: AppBar(
        title: const Text('Measurement Results'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () {
              _shareMeasurement(
                name: name,
                area: area,
                acres: acres,
                perimeter: perimeter,
                corners: corners,
                accuracy: accuracy,
                boundary: boundary,
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Success Banner
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.successGreen.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.successGreen, width: 2),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle,
                      color: AppTheme.successGreen,
                      size: 32,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Measurement completed successfully!',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: AppTheme.successGreen,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            name,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: AppTheme.successGreen),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Main Measurements
              Text(
                'Total Area',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            Text(
                              area.toStringAsFixed(1),
                              style: Theme.of(context).textTheme.displayMedium
                                  ?.copyWith(
                                    color: AppTheme.primaryGreen,
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Square Meters',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            Text(
                              acres.toStringAsFixed(2),
                              style: Theme.of(context).textTheme.displayMedium
                                  ?.copyWith(
                                    color: AppTheme.primaryGreen,
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Acres',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Additional Info
              Text(
                'Details',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: InfoCard(
                      label: 'Perimeter',
                      value: '${perimeter.toStringAsFixed(1)} m',
                      icon: Icons.straighten,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InfoCard(
                      label: 'Corners',
                      value: '$corners',
                      icon: Icons.place,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Accuracy Score
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _getAccuracyColor(
                            accuracy,
                          ).withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.verified,
                          color: _getAccuracyColor(accuracy),
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Accuracy Score',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Expanded(
                                  child: LinearProgressIndicator(
                                    value: accuracy,
                                    backgroundColor: Colors.grey[300],
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      _getAccuracyColor(accuracy),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  '${(accuracy * 100).toStringAsFixed(0)}%',
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(
                                        color: _getAccuracyColor(accuracy),
                                        fontWeight: FontWeight.bold,
                                      ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Quick Actions
              Text(
                'Quick Actions',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: ActionButton(
                      label: 'Calculate Fence',
                      icon: Icons.fence,
                      onPressed: () {
                        Navigator.pushNamed(context, '/fence-calculator');
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ActionButton(
                      label: 'Compare Deed',
                      icon: Icons.description,
                      onPressed: () {
                        Navigator.pushNamed(context, '/title-deed-matcher');
                      },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: ActionButton(
                      label: 'Land Insights',
                      icon: Icons.analytics,
                      onPressed: () {
                        Navigator.pushNamed(context, '/land-insights');
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ActionButton(
                      label: 'Check Disputes',
                      icon: Icons.warning_amber,
                      onPressed: () {
                        Navigator.pushNamed(context, '/dispute-visualizer');
                      },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Measurement Details - Always show for real ARCore data
              Text(
                'Coordinate Points',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 12),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ...boundary.points.asMap().entries.map((entry) {
                        final index = entry.key;
                        final point = entry.value;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Container(
                                width: 30,
                                height: 30,
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryGreen,
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(
                                    '${index + 1}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'X: ${point.x.toStringAsFixed(2)}, Y: ${point.y.toStringAsFixed(2)}, Z: ${point.z.toStringAsFixed(2)}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _shareMeasurement({
    required String name,
    required double area,
    required double acres,
    required double perimeter,
    required int corners,
    required double accuracy,
    required Boundary boundary,
  }) {
    final buffer = StringBuffer();

    buffer.writeln('📍 ShambaAR Land Measurement Report');
    buffer.writeln('═' * 40);
    buffer.writeln();
    buffer.writeln('Plot Name: $name');
    buffer.writeln('Date: ${DateTime.now().toString().split(' ')[0]}');
    buffer.writeln();
    buffer.writeln('📐 MEASUREMENTS');
    buffer.writeln('─' * 40);
    buffer.writeln('Total Area: ${area.toStringAsFixed(2)} m²');
    buffer.writeln('           (${acres.toStringAsFixed(4)} acres)');
    buffer.writeln('Perimeter: ${perimeter.toStringAsFixed(2)} m');
    buffer.writeln('Corners: $corners points');
    buffer.writeln('Accuracy: ${(accuracy * 100).toStringAsFixed(0)}%');
    buffer.writeln();
    buffer.writeln('📍 COORDINATE POINTS (ARCore Data)');
    buffer.writeln('─' * 40);
    for (var i = 0; i < boundary.points.length; i++) {
      final point = boundary.points[i];
      buffer.writeln(
        'Point ${i + 1}: X=${point.x.toStringAsFixed(2)}, '
        'Y=${point.y.toStringAsFixed(2)}, Z=${point.z.toStringAsFixed(2)}',
      );
    }
    buffer.writeln();
    buffer.writeln('─' * 40);
    buffer.writeln('Generated by ShambaAR');
    buffer.writeln('Offline-first AR Land Measurement');

    Share.share(buffer.toString(), subject: 'Land Measurement: $name');
  }

  Color _getAccuracyColor(double accuracy) {
    if (accuracy >= 0.9) return AppTheme.successGreen;
    if (accuracy >= 0.7) return AppTheme.warningYellow;
    return AppTheme.errorRed;
  }
}
