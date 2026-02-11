import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../core/models.dart';
import '../features/title_deed_matcher_module.dart';

class TitleDeedMatcherScreen extends StatefulWidget {
  const TitleDeedMatcherScreen({super.key});

  @override
  State<TitleDeedMatcherScreen> createState() => _TitleDeedMatcherScreenState();
}

class _TitleDeedMatcherScreenState extends State<TitleDeedMatcherScreen> {
  final TextEditingController _deedAreaController = TextEditingController();
  bool _hasCompared = false;
  Boundary? _measuredBoundary;
  TitleDeedMatchResult? _matchResult;

  @override
  void initState() {
    super.initState();
    // Get real boundary from navigation arguments
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is Boundary) {
        _measuredBoundary = args;
      } else if (args is LandPlot) {
        _measuredBoundary = args.boundary;
      }
    });
  }

  void _compareWithDeed() {
    final deedArea = double.tryParse(_deedAreaController.text) ?? 0;
    if (deedArea == 0) return;

    if (_measuredBoundary == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please measure your land first using AR Camera'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Use real TitleDeedMatcherModule with actual ARCore boundary
    final result = TitleDeedMatcherModule.compareWithDeed(
      measuredBoundary: _measuredBoundary!,
      titleDeedArea: deedArea,
    );

    setState(() {
      _matchResult = result;
      _hasCompared = true;
    });
  }

  Color _getMatchColor() {
    if (_matchResult == null) return AppTheme.successGreen;

    switch (_matchResult!.matchLevel) {
      case MatchLevel.excellent:
      case MatchLevel.good:
        return AppTheme.successGreen;
      case MatchLevel.fair:
        return AppTheme.warningYellow;
      case MatchLevel.poor:
        return AppTheme.errorRed;
    }
  }

  String _getMatchText() {
    if (_matchResult == null) return '';

    switch (_matchResult!.matchLevel) {
      case MatchLevel.excellent:
        return 'Excellent Match';
      case MatchLevel.good:
        return 'Good Match';
      case MatchLevel.fair:
        return 'Fair Match';
      case MatchLevel.poor:
        return 'Significant Difference';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.softBeige,
      appBar: AppBar(title: const Text('Title Deed Matcher')),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Info Banner
              const InstructionBanner(
                message:
                    'Compare your measurement with title deed specifications',
                icon: Icons.description,
                backgroundColor: AppTheme.infoBlue,
              ),

              const SizedBox(height: 24),

              // Measured Area
              Text(
                'Your Measurement',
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
                      const Icon(
                        Icons.check_circle,
                        size: 48,
                        color: AppTheme.primaryGreen,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '${_measuredBoundary?.area.toStringAsFixed(1) ?? '0.0'} m²',
                        style: Theme.of(context).textTheme.displayMedium
                            ?.copyWith(
                              color: AppTheme.primaryGreen,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '(${(_measuredBoundary?.areaInAcres ?? 0.0).toStringAsFixed(2)} acres)',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Title Deed Input
              Text(
                'Title Deed Specifications',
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
                      TextField(
                        controller: _deedAreaController,
                        decoration: const InputDecoration(
                          labelText: 'Title Deed Area (m²)',
                          prefixIcon: Icon(Icons.document_scanner),
                          helperText: 'Enter the area from your title deed',
                        ),
                        keyboardType: TextInputType.number,
                      ),

                      const SizedBox(height: 16),

                      SizedBox(
                        width: double.infinity,
                        child: ActionButton(
                          label: 'Compare',
                          icon: Icons.compare_arrows,
                          onPressed: _compareWithDeed,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (_hasCompared && _matchResult != null) ...[
                const SizedBox(height: 24),

                // Comparison Result
                Text(
                  'Comparison Result',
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
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: _getMatchColor().withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _getMatchColor(),
                              width: 2,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                _matchResult!.matchLevel ==
                                            MatchLevel.excellent ||
                                        _matchResult!.matchLevel ==
                                            MatchLevel.good
                                    ? Icons.check_circle
                                    : _matchResult!.matchLevel ==
                                          MatchLevel.fair
                                    ? Icons.warning
                                    : Icons.error,
                                color: _getMatchColor(),
                                size: 32,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                _getMatchText(),
                                style: Theme.of(context).textTheme.headlineSmall
                                    ?.copyWith(
                                      color: _getMatchColor(),
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Comparison Details
                        _buildComparisonRow(
                          'Measured Area',
                          '${_matchResult!.measuredArea.toStringAsFixed(1)} m²',
                        ),
                        const Divider(height: 24),
                        _buildComparisonRow(
                          'Title Deed Area',
                          '${_matchResult!.titleDeedArea.toStringAsFixed(1)} m²',
                        ),
                        const Divider(height: 24),
                        _buildComparisonRow(
                          'Difference',
                          '${_matchResult!.difference > 0 ? '+' : ''}${_matchResult!.difference.toStringAsFixed(1)} m²',
                          valueColor: _matchResult!.difference > 0
                              ? AppTheme.primaryGreen
                              : AppTheme.errorRed,
                        ),
                        const Divider(height: 24),
                        _buildComparisonRow(
                          'Percentage Difference',
                          '${_matchResult!.percentDifference.toStringAsFixed(2)}%',
                          valueColor: _getMatchColor(),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Land Status
                if (_matchResult!.landStatus != LandStatus.exactMatch) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _matchResult!.landStatus == LandStatus.extraLand
                          ? Colors.green.withValues(alpha: 0.1)
                          : Colors.orange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _matchResult!.landStatus == LandStatus.extraLand
                            ? Colors.green
                            : Colors.orange,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _matchResult!.landStatus == LandStatus.extraLand
                              ? Icons.trending_up
                              : Icons.trending_down,
                          color:
                              _matchResult!.landStatus == LandStatus.extraLand
                              ? Colors.green
                              : Colors.orange,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _matchResult!.landStatus == LandStatus.extraLand
                                ? 'Your land is ${_matchResult!.difference.abs().toStringAsFixed(1)} m² larger than the deed'
                                : 'Your land is ${_matchResult!.difference.abs().toStringAsFixed(1)} m² smaller than the deed',
                            style: TextStyle(
                              color:
                                  _matchResult!.landStatus ==
                                      LandStatus.extraLand
                                  ? Colors.green[900]
                                  : Colors.orange[900],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Recommendation
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.lightbulb_outline, color: Colors.blue),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          TitleDeedMatcherModule.getRecommendation(
                            _matchResult!,
                          ),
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

  Widget _buildComparisonRow(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 16)),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
