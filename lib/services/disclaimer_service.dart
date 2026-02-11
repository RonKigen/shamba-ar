import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';

/// Legal disclaimer and first-time user guidance
class DisclaimerService {
  static const String _disclaimerKey = 'has_seen_disclaimer';
  static const String _versionKey = 'disclaimer_version';
  static const int _currentVersion = 1;

  /// Show disclaimer on first app launch
  static Future<void> showIfNeeded(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    final hasSeen = prefs.getBool(_disclaimerKey) ?? false;
    final version = prefs.getInt(_versionKey) ?? 0;

    if (!hasSeen || version < _currentVersion) {
      if (context.mounted) {
        await _showDisclaimer(context);
        await prefs.setBool(_disclaimerKey, true);
        await prefs.setInt(_versionKey, _currentVersion);
      }
    }
  }

  static Future<void> _showDisclaimer(BuildContext context) async {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.info_outline, color: AppTheme.infoBlue, size: 28),
            const SizedBox(width: 12),
            const Text('Important Information'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSection(
                context,
                'ShambaAR Land Measurement',
                'ShambaAR uses ARCore technology for land boundary measurement. This tool is designed for farm planning and rough area estimation.',
              ),
              const SizedBox(height: 16),
              _buildSection(
                context,
                '✅ What You CAN Use This For:',
                '• Farm boundary planning\n• Land area estimation (±30cm-2m accuracy)\n• Fencing material calculations\n• Agricultural planning\n• Rough real estate measurements',
              ),
              const SizedBox(height: 16),
              _buildSection(
                context,
                '❌ What This is NOT For:',
                '• Legal land surveys\n• Court evidence\n• Government title deeds\n• Property disputes\n• Land registration\n• Measurements requiring <30cm accuracy',
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.warningYellow.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.warningYellow),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '⚠️ IMPORTANT DISCLAIMER',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.earthBrown,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'For legal surveys, title deeds, or land disputes, you MUST hire a licensed professional surveyor. ShambaAR measurements are NOT legally binding.',
                      style: TextStyle(color: AppTheme.earthBrown),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _buildSection(
                context,
                'Accuracy Information:',
                '• Best accuracy: ±30cm (small plots <20m)\n• Fair accuracy: ±1-2m (medium plots 20-100m)\n• GPS-hybrid mode recommended for large areas\n\nAccuracy depends on lighting, phone stability, and ground plane quality.',
              ),
              const SizedBox(height: 16),
              Text(
                'By continuing, you acknowledge that you understand these limitations and will use ShambaAR responsibly.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('I Understand'),
          ),
        ],
      ),
    );
  }

  static Widget _buildSection(
    BuildContext context,
    String title,
    String content,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(content, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }

  /// Force show disclaimer (from settings)
  static Future<void> showManual(BuildContext context) async {
    await _showDisclaimer(context);
  }
}
