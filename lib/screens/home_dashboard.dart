import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../services/measurement_service.dart';

class HomeDashboard extends StatefulWidget {
  const HomeDashboard({super.key});

  @override
  State<HomeDashboard> createState() => _HomeDashboardState();
}

class _HomeDashboardState extends State<HomeDashboard> {
  final MeasurementService _service = MeasurementService();

  @override
  void initState() {
    super.initState();
    _service.initialize();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.softBeige,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // App Bar
            SliverAppBar(
              floating: true,
              backgroundColor: AppTheme.primaryGreen,
              expandedHeight: 120,
              flexibleSpace: FlexibleSpaceBar(
                title: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  mainAxisSize: MainAxisSize
                      .min, // FIX: Use minimum size to prevent overflow
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Flexible(
                      child: Text(
                        'ShambaAR',
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(
                              color: AppTheme.highContrastWhite,
                              fontWeight: FontWeight.bold,
                            ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Flexible(
                      child: Text(
                        'Land Intelligence Platform',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.highContrastWhite.withOpacity(0.9),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                titlePadding: const EdgeInsets.only(
                  left: 16,
                  bottom: 10,
                ), // Reduced from 12 to 10
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.notifications_outlined),
                  onPressed: () {},
                ),
              ],
            ),

            // Content
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Primary Action Card
                    PrimaryActionCard(
                      title: 'Measure Land',
                      subtitle: 'Use AR to measure your land accurately',
                      icon: Icons.camera_alt,
                      onTap: () {
                        Navigator.pushNamed(context, '/ar-camera');
                      },
                    ),

                    const SizedBox(height: 24),

                    // Section Title
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        'Tools & Features',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Feature Cards
                    FeatureCard(
                      title: 'Fence Calculator',
                      description: 'Calculate fencing materials and costs',
                      icon: Icons.fence,
                      iconColor: AppTheme.earthBrown,
                      onTap: () {
                        Navigator.pushNamed(context, '/fence-calculator');
                      },
                    ),

                    FeatureCard(
                      title: 'Title Deed Check',
                      description: 'Compare measurements with title deed',
                      icon: Icons.description,
                      iconColor: AppTheme.infoBlue,
                      onTap: () {
                        Navigator.pushNamed(context, '/title-deed');
                      },
                    ),

                    FeatureCard(
                      title: 'Dispute Mode',
                      description: 'Visualize boundary disputes',
                      icon: Icons.warning_amber,
                      iconColor: AppTheme.warningYellow,
                      onTap: () {
                        Navigator.pushNamed(context, '/dispute-visualizer');
                      },
                    ),

                    FeatureCard(
                      title: 'Land Insights',
                      description: 'Slope, flood risk, and valuation analysis',
                      icon: Icons.analytics,
                      iconColor: AppTheme.successGreen,
                      onTap: () {
                        Navigator.pushNamed(context, '/land-insights');
                      },
                    ),

                    const SizedBox(height: 24),

                    // Quick Stats
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        'Quick Stats',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    Row(
                      children: [
                        Expanded(
                          child: InfoCard(
                            label: 'Plots Saved',
                            value: '${_service.savedPlots.length}',
                            icon: Icons.save,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: InfoCard(
                            label: 'Total Area',
                            value:
                                '${_service.totalArea.toStringAsFixed(1)} acres',
                            icon: Icons.landscape,
                            iconColor: AppTheme.accentGreen,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 80), // Space for bottom nav
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
