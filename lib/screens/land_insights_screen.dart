import 'package:flutter/material.dart';
import 'package:currency_sdk/currency_sdk.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../core/models.dart';
import '../core/geometry_engine.dart';
import '../features/land_insights_module.dart';

class LandInsightsScreen extends StatefulWidget {
  const LandInsightsScreen({super.key});

  @override
  State<LandInsightsScreen> createState() => _LandInsightsScreenState();
}

class _LandInsightsScreenState extends State<LandInsightsScreen> {
  LandInsightsResult? _insights;
  final CurrencyClient _currencyClient = CurrencyClient();
  String _selectedCurrency = 'KES';
  bool _currencyInitialized = false;

  // Popular currencies for quick access
  final List<String> _popularCurrencies = [
    'KES',
    'USD',
    'EUR',
    'GBP',
    'ZAR',
    'NGN',
    'GHS',
    'TZS',
    'UGX',
  ];

  @override
  void initState() {
    super.initState();
    _initializeCurrency();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is Boundary) {
        setState(() {
          _insights = LandInsightsModule.generateInsights(boundary: args);
        });
      } else if (args is LandPlot) {
        setState(() {
          _insights = LandInsightsModule.generateInsights(
            boundary: args.boundary,
          );
        });
      } else {
        // No real data - show message to measure land first
        setState(() {
          _insights = null;
        });
      }
    });
  }

  Future<void> _initializeCurrency() async {
    try {
      await _currencyClient.initialize();
      setState(() {
        _currencyInitialized = true;
      });
    } catch (e) {
      // Silently fail, will use KES
      setState(() {
        _currencyInitialized = true;
      });
    }
  }

  Future<double> _convertCurrency(double amountInKES) async {
    if (!_currencyInitialized) return amountInKES;
    if (_selectedCurrency == 'KES') return amountInKES;

    try {
      return await _currencyClient.convert(
        amount: amountInKES,
        from: 'KES',
        to: _selectedCurrency,
      );
    } catch (e) {
      return amountInKES;
    }
  }

  String _getCurrencyName(String code) {
    final names = {
      'KES': '🇰🇪 KES',
      'USD': '🇺🇸 USD',
      'EUR': '🇪🇺 EUR',
      'GBP': '🇬🇧 GBP',
      'ZAR': '🇿🇦 ZAR',
      'NGN': '🇳🇬 NGN',
      'GHS': '🇬🇭 GHS',
      'TZS': '🇹🇿 TZS',
      'UGX': '🇺🇬 UGX',
    };
    return names[code] ?? code;
  }

  @override
  void dispose() {
    _currencyClient.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_insights == null) {
      return Scaffold(
        backgroundColor: AppTheme.softBeige,
        appBar: AppBar(title: const Text('Land Insights')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.landscape_outlined,
                  size: 80,
                  color: AppTheme.primaryGreen.withOpacity(0.5),
                ),
                const SizedBox(height: 24),
                Text(
                  'No Land Data Available',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  'Measure your land using AR Measure to get personalized insights about terrain, crops, and valuation.',
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: Colors.black54),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.pushNamed(context, '/ar-measure');
                  },
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Measure Land Now'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final insights = _insights!; // Safe non-null assertion after check

    return Scaffold(
      backgroundColor: AppTheme.softBeige,
      appBar: AppBar(title: const Text('Land Insights')),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              const InstructionBanner(
                message: 'AI-powered analysis of your land characteristics',
                icon: Icons.analytics,
                backgroundColor: AppTheme.accentGreen,
              ),

              const SizedBox(height: 24),

              // Overall Score
              Text(
                'Land Quality Score',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 12),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      SizedBox(
                        width: 120,
                        height: 120,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            CircularProgressIndicator(
                              value: insights.qualityScore / 100,
                              strokeWidth: 12,
                              backgroundColor: AppTheme.accentGreen.withValues(
                                alpha: 0.2,
                              ),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                _getScoreColor(insights.qualityScore),
                              ),
                            ),
                            Center(
                              child: Text(
                                insights.qualityScore.toInt().toString(),
                                style: Theme.of(context).textTheme.displayLarge
                                    ?.copyWith(
                                      color: _getScoreColor(
                                        insights.qualityScore,
                                      ),
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _getQualityRating(insights.qualityScore),
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Based on slope, soil, and location analysis',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.highContrastText.withValues(
                            alpha: 0.6,
                          ),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Terrain Analysis
              Text(
                'Terrain Analysis',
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
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: _getSlopeColor(
                                insights.terrainAnalysis.averageSlope,
                              ).withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.terrain,
                              color: _getSlopeColor(
                                insights.terrainAnalysis.averageSlope,
                              ),
                              size: 32,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  insights.terrainAnalysis.slopeDescription,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Average slope: ${insights.terrainAnalysis.averageSlope.toStringAsFixed(1)}°',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: _getSlopeColor(
                                insights.terrainAnalysis.averageSlope,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _getSuitabilityText(
                                insights.terrainAnalysis.averageSlope,
                              ),
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: AppTheme.highContrastWhite,
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _getTerrainRecommendations(
                          insights.terrainAnalysis.averageSlope,
                        ),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.highContrastText.withValues(
                            alpha: 0.7,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _InsightBar(
                        label: 'Flat (<5°)',
                        percentage:
                            insights
                                .terrainAnalysis
                                .slopeDistribution[SlopeCategory.flat] ??
                            0.0,
                        color: AppTheme.successGreen,
                      ),
                      const SizedBox(height: 8),
                      _InsightBar(
                        label: 'Gentle (5-15°)',
                        percentage:
                            insights
                                .terrainAnalysis
                                .slopeDistribution[SlopeCategory.gentle] ??
                            0.0,
                        color: AppTheme.warningYellow,
                      ),
                      const SizedBox(height: 8),
                      _InsightBar(
                        label: 'Steep (>15°)',
                        percentage:
                            (insights
                                    .terrainAnalysis
                                    .slopeDistribution[SlopeCategory
                                    .moderate] ??
                                0.0) +
                            (insights
                                    .terrainAnalysis
                                    .slopeDistribution[SlopeCategory.steep] ??
                                0.0),
                        color: AppTheme.errorRed,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Flood Risk
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color:
                              insights.terrainAnalysis.floodRisk ==
                                  FloodRisk.low
                              ? AppTheme.successGreen.withValues(alpha: 0.2)
                              : insights.terrainAnalysis.floodRisk ==
                                    FloodRisk.moderate
                              ? AppTheme.warningYellow.withValues(alpha: 0.2)
                              : AppTheme.errorRed.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.water_damage,
                          color:
                              insights.terrainAnalysis.floodRisk ==
                                  FloodRisk.low
                              ? AppTheme.successGreen
                              : insights.terrainAnalysis.floodRisk ==
                                    FloodRisk.moderate
                              ? AppTheme.warningYellow
                              : AppTheme.errorRed,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Flood Risk',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${insights.terrainAnalysis.floodRisk.toString().split('.').last[0].toUpperCase()}${insights.terrainAnalysis.floodRisk.toString().split('.').last.substring(1)} risk based on slope analysis',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Crop Recommendations
              Text(
                'Recommended Crops',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 12),

              ...insights.cropRecommendations.map(
                (crop) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: AppTheme.accentGreen.withValues(
                                alpha: 0.2,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Center(
                              child: Text(
                                _getCropIcon(crop.crop),
                                style: const TextStyle(fontSize: 32),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      crop.crop,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppTheme.successGreen,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        _getSuitabilityPercentage(
                                          crop.suitability,
                                        ),
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall
                                            ?.copyWith(
                                              color: AppTheme.highContrastWhite,
                                              fontWeight: FontWeight.bold,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  crop.reason,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: AppTheme.highContrastText
                                            .withValues(alpha: 0.7),
                                      ),
                                ),
                                const SizedBox(height: 8),
                                LinearProgressIndicator(
                                  value: _getSuitabilityValue(crop.suitability),
                                  backgroundColor: AppTheme.accentGreen
                                      .withValues(alpha: 0.2),
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                        AppTheme.successGreen,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Valuation Estimate
              Text(
                'Estimated Value',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 12),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      // Currency Selector
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Currency'),
                          DropdownButton<String>(
                            value: _selectedCurrency,
                            items: _popularCurrencies.map((currency) {
                              return DropdownMenuItem(
                                value: currency,
                                child: Text(_getCurrencyName(currency)),
                              );
                            }).toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() {
                                  _selectedCurrency = value;
                                });
                              }
                            },
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      // Per m² Value
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Per m²'),
                          if (_currencyInitialized)
                            FutureBuilder<double>(
                              future: _convertCurrency(
                                insights.valuation.pricePerSquareMeter,
                              ),
                              builder: (context, snapshot) {
                                if (!snapshot.hasData) {
                                  return const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  );
                                }
                                return Text(
                                  '$_selectedCurrency ${snapshot.data!.toStringAsFixed(0)}',
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(
                                        color: AppTheme.primaryGreen,
                                        fontWeight: FontWeight.bold,
                                      ),
                                );
                              },
                            )
                          else
                            Text(
                              'KES ${insights.valuation.pricePerSquareMeter.toStringAsFixed(0)}',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(
                                    color: AppTheme.primaryGreen,
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                        ],
                      ),
                      const Divider(height: 24),
                      // Total Value
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total Value'),
                          if (_currencyInitialized)
                            FutureBuilder<double>(
                              future: _convertCurrency(
                                insights.valuation.totalEstimate,
                              ),
                              builder: (context, snapshot) {
                                if (!snapshot.hasData) {
                                  return const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  );
                                }
                                return Text(
                                  '$_selectedCurrency ${snapshot.data!.toStringAsFixed(0)}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .displaySmall
                                      ?.copyWith(
                                        color: AppTheme.primaryGreen,
                                        fontWeight: FontWeight.bold,
                                      ),
                                );
                              },
                            )
                          else
                            Text(
                              'KES ${insights.valuation.totalEstimate.toStringAsFixed(0)}',
                              style: Theme.of(context).textTheme.displaySmall
                                  ?.copyWith(
                                    color: AppTheme.primaryGreen,
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.blue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.blue),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.info_outline,
                              color: Colors.blue,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Estimated value based on terrain analysis and land quality. Actual market value may vary. Confidence: ${(insights.valuation.confidence * 100).toInt()}%',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: Colors.blue[900]),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Data Source Info
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.accentGreen.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.accentGreen),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_outline,
                      color: AppTheme.accentGreen,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Analysis based on ${insights.boundary.area.toStringAsFixed(0)} m² measured area with ${(insights.boundary.accuracyScore * 100).toStringAsFixed(0)}% measurement accuracy.',
                        style: TextStyle(color: Colors.green[900]),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getScoreColor(double score) {
    if (score >= 75) return AppTheme.successGreen;
    if (score >= 50) return AppTheme.warningYellow;
    return AppTheme.errorRed;
  }

  Color _getSlopeColor(double slope) {
    if (slope < 5) return AppTheme.successGreen;
    if (slope < 15) return AppTheme.warningYellow;
    return AppTheme.errorRed;
  }

  String _getQualityRating(double score) {
    if (score >= 75) return 'Excellent Quality Land';
    if (score >= 50) return 'Good Quality Land';
    if (score >= 25) return 'Fair Quality Land';
    return 'Poor Quality Land';
  }

  String _getSuitabilityText(double slope) {
    if (slope < 5) return 'Excellent';
    if (slope < 15) return 'Good';
    return 'Fair';
  }

  String _getTerrainRecommendations(double slope) {
    if (slope < 5) {
      return 'Suitable for: Farming, construction, minimal erosion risk';
    }
    if (slope < 15) {
      return 'Suitable for: Terraced farming, selective construction';
    }
    return 'Suitable for: Forestry, erosion control measures needed';
  }

  String _getCropIcon(String crop) {
    switch (crop.toLowerCase()) {
      case 'maize':
        return '🌽';
      case 'beans':
        return '🫘';
      case 'vegetables':
        return '🥬';
      case 'coffee':
        return '☕';
      case 'tea':
        return '🍵';
      case 'tree crops':
        return '🌳';
      default:
        return '🌾';
    }
  }

  String _getSuitabilityPercentage(CropSuitability suitability) {
    switch (suitability) {
      case CropSuitability.excellent:
        return '95%';
      case CropSuitability.good:
        return '75%';
      case CropSuitability.fair:
        return '50%';
      case CropSuitability.poor:
        return '25%';
    }
  }

  double _getSuitabilityValue(CropSuitability suitability) {
    switch (suitability) {
      case CropSuitability.excellent:
        return 0.95;
      case CropSuitability.good:
        return 0.75;
      case CropSuitability.fair:
        return 0.50;
      case CropSuitability.poor:
        return 0.25;
    }
  }
}

class _InsightBar extends StatelessWidget {
  final String label;
  final double percentage;
  final Color color;

  const _InsightBar({
    required this.label,
    required this.percentage,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            Text(
              '${(percentage * 100).toInt()}%',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: percentage,
          backgroundColor: color.withValues(alpha: 0.2),
          valueColor: AlwaysStoppedAnimation<Color>(color),
        ),
      ],
    );
  }
}
