import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/disclaimer_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.softBeige,
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const SizedBox(height: 8),

          // Measurement Settings
          _SectionHeader(title: 'Measurement'),
          _SettingsTile(
            icon: Icons.straighten,
            title: 'Unit System',
            subtitle: 'Metric (meters, acres)',
            onTap: () {},
          ),
          _SettingsTile(
            icon: Icons.gps_fixed,
            title: 'GPS Accuracy',
            subtitle: 'High accuracy mode',
            onTap: () {},
          ),

          const SizedBox(height: 16),

          // Display Settings
          _SectionHeader(title: 'Display'),
          _SettingsTile(
            icon: Icons.brightness_6,
            title: 'Brightness',
            subtitle: 'Auto-adjust for outdoor use',
            onTap: () {},
          ),
          _SettingsTile(
            icon: Icons.language,
            title: 'Language',
            subtitle: 'English',
            onTap: () {},
          ),

          const SizedBox(height: 16),

          // Data Settings
          _SectionHeader(title: 'Data Management'),
          _SettingsTile(
            icon: Icons.cloud_upload,
            title: 'Backup Data',
            subtitle: 'Last backup: Dec 20, 2025',
            onTap: () {},
          ),
          _SettingsTile(
            icon: Icons.file_download,
            title: 'Export All Plots',
            subtitle: 'Save as PDF or CSV',
            onTap: () {},
          ),
          _SettingsTile(
            icon: Icons.delete_outline,
            title: 'Clear Cache',
            subtitle: '45 MB cached data',
            onTap: () {},
          ),

          const SizedBox(height: 16),

          // About
          _SectionHeader(title: 'About'),
          _SettingsTile(
            icon: Icons.info_outline,
            title: 'App Version',
            subtitle: '1.0.0 (Production Ready)',
            onTap: () {},
          ),
          _SettingsTile(
            icon: Icons.warning_amber_outlined,
            title: 'View Disclaimer',
            subtitle: 'Important usage information',
            onTap: () => DisclaimerService.showManual(context),
          ),
          _SettingsTile(
            icon: Icons.privacy_tip_outlined,
            title: 'Privacy Policy',
            subtitle: 'View privacy policy',
            onTap: () {},
          ),
          _SettingsTile(
            icon: Icons.gavel,
            title: 'Terms of Service',
            subtitle: 'View terms and conditions',
            onTap: () {},
          ),
          _SettingsTile(
            icon: Icons.help_outline,
            title: 'Help & Support',
            subtitle: 'Contact support team',
            onTap: () {},
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          color: AppTheme.primaryGreen,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppTheme.primaryGreen),
      title: Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
      ),
      subtitle: Text(subtitle),
      trailing: Icon(
        Icons.chevron_right,
        color: AppTheme.highContrastText.withOpacity(0.3),
      ),
      onTap: onTap,
    );
  }
}
