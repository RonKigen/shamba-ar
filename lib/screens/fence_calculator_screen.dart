import 'package:flutter/material.dart';
import 'package:currency_sdk/currency_sdk.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../core/geometry_engine.dart';
import '../core/models.dart';
import '../features/fence_calculator_module.dart';

class FenceCalculatorScreen extends StatefulWidget {
  const FenceCalculatorScreen({super.key});

  @override
  State<FenceCalculatorScreen> createState() => _FenceCalculatorScreenState();
}

class _FenceCalculatorScreenState extends State<FenceCalculatorScreen> {
  final TextEditingController _perimeterController = TextEditingController();
  final CurrencyClient _currencyClient = CurrencyClient();

  FenceCalculationResult? _result;
  int _selectedSpecIndex = 0;
  final List<FenceSpecification> _presets = FenceCalculatorModule.getPresets();
  Boundary? _realBoundary;
  String _selectedCurrency = 'USD';
  bool _currencyInitialized = false;

  // Popular currencies for quick access
  final List<String> _popularCurrencies = [
    'USD',
    'KES',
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
    // Get real boundary from navigation arguments if available
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is Boundary) {
        _realBoundary = args;
        _perimeterController.text = args.perimeter.toStringAsFixed(1);
        _calculate();
      } else if (args is LandPlot) {
        _realBoundary = args.boundary;
        _perimeterController.text = args.boundary.perimeter.toStringAsFixed(1);
        _calculate();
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
      // Silently fail, will use USD
      setState(() {
        _currencyInitialized = true;
      });
    }
  }

  @override
  void dispose() {
    _perimeterController.dispose();
    _currencyClient.dispose();
    super.dispose();
  }

  void _calculate() {
    final perimeter = double.tryParse(_perimeterController.text) ?? 0;

    if (perimeter > 0) {
      // Use real boundary if available, otherwise create from perimeter
      final boundary = _realBoundary ?? _createBoundaryFromPerimeter(perimeter);

      // Use real FenceCalculatorModule with actual boundary data
      final result = FenceCalculatorModule.calculate(
        boundary: boundary,
        spec: _presets[_selectedSpecIndex],
      );

      setState(() {
        _result = result;
      });
    }
  }

  Boundary _createBoundaryFromPerimeter(double perimeter) {
    // Create square boundary from perimeter
    final side = perimeter / 4;
    return Boundary(
      id: 'temp',
      name: 'Temp',
      points: [
        Point3D(0, 0, 0),
        Point3D(side, 0, 0),
        Point3D(side, side, 0),
        Point3D(0, side, 0),
      ],
      createdAt: DateTime.now(),
      accuracyScore: 0,
      type: BoundaryType.measurement,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.softBeige,
      appBar: AppBar(title: const Text('Fence Calculator')),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Info Banner
              const InstructionBanner(
                message: 'Calculate materials needed for fencing your land',
                icon: Icons.fence,
                backgroundColor: AppTheme.earthBrown,
              ),

              const SizedBox(height: 24),

              // Input Section
              Text(
                'Fence Specifications',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 16),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Currency Selector
                      DropdownButtonFormField<String>(
                        value: _selectedCurrency,
                        decoration: const InputDecoration(
                          labelText: 'Currency',
                          prefixIcon: Icon(Icons.attach_money),
                        ),
                        items: _popularCurrencies.map((currency) {
                          return DropdownMenuItem(
                            value: currency,
                            child: Text(
                              '$currency ${_getCurrencyName(currency)}',
                            ),
                          );
                        }).toList(),
                        onChanged: (currency) {
                          if (currency != null) {
                            setState(() {
                              _selectedCurrency = currency;
                            });
                          }
                        },
                      ),

                      const SizedBox(height: 16),

                      // Perimeter Input
                      TextField(
                        controller: _perimeterController,
                        decoration: const InputDecoration(
                          labelText: 'Perimeter (meters)',
                          prefixIcon: Icon(Icons.straighten),
                        ),
                        keyboardType: TextInputType.number,
                        onChanged: (_) => _calculate(),
                      ),

                      const SizedBox(height: 16),

                      // Fence Type Selector
                      DropdownButtonFormField<int>(
                        value: _selectedSpecIndex,
                        decoration: const InputDecoration(
                          labelText: 'Fence Type',
                          prefixIcon: Icon(Icons.fence),
                        ),
                        items: List.generate(_presets.length, (index) {
                          return DropdownMenuItem(
                            value: index,
                            child: Text(_presets[index].name),
                          );
                        }),
                        onChanged: (index) {
                          if (index != null) {
                            setState(() {
                              _selectedSpecIndex = index;
                              _calculate();
                            });
                          }
                        },
                      ),

                      const SizedBox(height: 16),

                      // Spec Details
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.accentGreen.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Post Spacing: ${_presets[_selectedSpecIndex].postSpacing}m',
                            ),
                            Text(
                              'Wire Strands: ${_presets[_selectedSpecIndex].numberOfStrands}',
                            ),
                            if (_currencyInitialized) ...[
                              FutureBuilder<double>(
                                future: _convertCurrency(
                                  _presets[_selectedSpecIndex].costPerPost,
                                ),
                                builder: (context, snapshot) {
                                  if (!snapshot.hasData) {
                                    return const Text('Loading...');
                                  }
                                  return Text(
                                    'Cost per Post: $_selectedCurrency ${snapshot.data!.toStringAsFixed(2)}',
                                  );
                                },
                              ),
                              FutureBuilder<double>(
                                future: _convertCurrency(
                                  _presets[_selectedSpecIndex]
                                      .costPerMeterOfWire,
                                ),
                                builder: (context, snapshot) {
                                  if (!snapshot.hasData) {
                                    return const Text('Loading...');
                                  }
                                  return Text(
                                    'Cost per Meter: $_selectedCurrency ${snapshot.data!.toStringAsFixed(2)}',
                                  );
                                },
                              ),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Disclaimer
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.blue.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.info_outline,
                              size: 16,
                              color: Colors.blue,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Prices are global estimates. Local contractor prices may vary.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.blue[900],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Results Section
              if (_result != null) ...[
                Text(
                  'Materials Needed',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),

                // Posts
                InfoCard(
                  label: 'Posts Required',
                  value: '${_result!.numberOfPosts}',
                  icon: Icons.location_pin,
                  iconColor: AppTheme.primaryGreen,
                ),

                const SizedBox(height: 12),

                // Wire
                InfoCard(
                  label: 'Wire Length',
                  value: '${_result!.totalWireLength.toStringAsFixed(1)}m',
                  icon: Icons.linear_scale,
                  iconColor: AppTheme.earthBrown,
                ),

                const SizedBox(height: 24),

                // Cost Breakdown
                Text(
                  'Cost Breakdown',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),

                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _buildCostRow('Posts', _result!.postsCost),
                        const Divider(height: 24),
                        _buildCostRow('Wire', _result!.wireCost),
                        const Divider(height: 24),
                        _buildCostRow(
                          'Total',
                          _result!.totalCost,
                          isTotal: true,
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Tip
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.lightbulb_outline, color: Colors.blue),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Tip: Use "Measure Land" feature to automatically import your plot perimeter for precise fence calculations.',
                          style: TextStyle(color: Colors.blue[900]),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCostRow(String label, double cost, {bool isTotal = false}) {
    if (!_currencyInitialized) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(label), const Text('...')],
      );
    }

    return FutureBuilder<double>(
      future: _convertCurrency(cost),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [Text(label), const Text('...')],
          );
        }

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: isTotal ? 18 : 16,
                fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            Text(
              '$_selectedCurrency ${snapshot.data!.toStringAsFixed(2)}',
              style: TextStyle(
                fontSize: isTotal ? 18 : 16,
                fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
                color: isTotal ? AppTheme.primaryGreen : null,
              ),
            ),
          ],
        );
      },
    );
  }

  Future<double> _convertCurrency(double amountInUSD) async {
    if (_selectedCurrency == 'USD') return amountInUSD;

    try {
      return await _currencyClient.convert(
        amount: amountInUSD,
        from: 'USD',
        to: _selectedCurrency,
      );
    } catch (e) {
      // If conversion fails, return USD amount
      return amountInUSD;
    }
  }

  String _getCurrencyName(String code) {
    const names = {
      'USD': '🇺🇸 US Dollar',
      'KES': '🇰🇪 Kenyan Shilling',
      'EUR': '🇪🇺 Euro',
      'GBP': '🇬🇧 British Pound',
      'ZAR': '🇿🇦 South African Rand',
      'NGN': '🇳🇬 Nigerian Naira',
      'GHS': '🇬🇭 Ghanaian Cedi',
      'TZS': '🇹🇿 Tanzanian Shilling',
      'UGX': '🇺🇬 Ugandan Shilling',
    };
    return names[code] ?? '';
  }
}
