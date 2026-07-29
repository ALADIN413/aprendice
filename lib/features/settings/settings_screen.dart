import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/di/service_locator.dart';
import '../../shared/services/pdf_export_service.dart';
import '../onboarding/onboarding_screen.dart';
import '../settings/pairing_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String _targetLanguage = 'Hindi';
  String _nativeLanguage = 'English';

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final deviceService = ref.read(deviceServiceProvider);
      final db = ref.read(databaseServiceProvider);
      final deviceId = await deviceService.getOrCreateDeviceId();
      final profile = await db.getDeviceProfile(deviceId);
      if (mounted && profile != null) {
        setState(() {
          _targetLanguage = _languageName(profile.targetLanguage);
          _nativeLanguage = _languageName(profile.nativeLanguage);
        });
      }
    } catch (_) {}
  }

  String _languageName(String code) {
    const names = {
      'en': 'English', 'hi': 'Hindi', 'ta': 'Tamil', 'es': 'Spanish',
      'fr': 'French', 'de': 'German', 'ja': 'Japanese', 'ko': 'Korean',
      'zh': 'Chinese', 'ar': 'Arabic', 'pt': 'Portuguese', 'bn': 'Bengali',
    };
    return names[code] ?? code;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionHeader('Language'),
          _buildSettingsTile(
            icon: Icons.translate,
            title: 'Target Language',
            subtitle: _targetLanguage,
            onTap: () {},
          ),
          _buildSettingsTile(
            icon: Icons.language,
            title: 'Native Language',
            subtitle: _nativeLanguage,
            onTap: () {},
          ),
          const SizedBox(height: 24),

          _buildSectionHeader('Learning'),
          _buildSettingsTile(
            icon: Icons.speed,
            title: 'TTS Speed',
            subtitle: '0.8x',
            onTap: () {},
          ),
          _buildSettingsTile(
            icon: Icons.notifications_outlined,
            title: 'Daily Reminder',
            subtitle: '9:00 AM',
            onTap: () {},
          ),
          const SizedBox(height: 24),

          _buildSectionHeader('Data'),
          _buildSettingsTile(
            icon: Icons.sync,
            title: 'Sync Progress',
            subtitle: 'Last synced: Never',
            onTap: () {},
          ),
          _buildSettingsTile(
            icon: Icons.download,
            title: 'Offline Packs',
            subtitle: '0 downloaded',
            onTap: () {},
          ),
          _buildSettingsTile(
            icon: Icons.file_download,
            title: 'Export Progress',
            subtitle: 'Generate PDF certificate',
            onTap: () {
              _showCertificateDialog(context);
            },
          ),
          const SizedBox(height: 24),

          _buildSectionHeader('Device'),
          _buildSettingsTile(
            icon: Icons.qr_code,
            title: 'Device Pairing',
            subtitle: 'Sync across devices',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PairingScreen()),
              );
            },
          ),
          _buildSettingsTile(
            icon: Icons.delete_outline,
            title: 'Clear Local Data',
            subtitle: 'Reset all progress',
            onTap: () {
              _showClearDataDialog(context);
            },
            isDestructive: true,
          ),
          const SizedBox(height: 24),

          const Center(
            child: Text(
              'Aprendice v1.0.0',
              style: TextStyle(
                color: AppColors.textSecondaryLight,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Center(
            child: Text(
              'No account needed. Your data stays on your device.',
              style: TextStyle(
                color: AppColors.textSecondaryLight,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          color: AppColors.primary,
          fontSize: 13,
        ),
      ),
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: isDestructive
              ? AppColors.error.withAlpha(20)
              : AppColors.primary.withAlpha(20),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          icon,
          color: isDestructive ? AppColors.error : AppColors.primary,
          size: 22,
        ),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: isDestructive ? AppColors.error : null,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          fontSize: 12,
          color: AppColors.textSecondaryLight,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right,
        color: AppColors.textSecondaryLight,
      ),
      onTap: onTap,
    );
  }

  void _showCertificateDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Progress Certificate'),
        content: const Text(
          'Generate a PDF certificate of your learning progress. '
          'This is created entirely on your device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              try {
                final db = ref.read(databaseServiceProvider);
                final deviceService = ref.read(deviceServiceProvider);
                final pdfExport = PdfExportService();

                final deviceId = await deviceService.getOrCreateDeviceId();
                final profile = await db.getDeviceProfile(deviceId);
                if (profile == null) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('No profile found. Complete onboarding first.')),
                  );
                  return;
                }

                final records = await db.getProgressForDevice(deviceId);
                final file = await pdfExport.generateProgressCertificate(
                  profile: profile,
                  progressRecords: records,
                );

                if (!context.mounted) return;
                await Printing.sharePdf(
                  bytes: await file.readAsBytes(),
                  filename: file.uri.pathSegments.last,
                );
              } catch (e) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Failed: $e')),
                );
              }
            },
            child: const Text('Generate'),
          ),
        ],
      ),
    );
  }

  void _showClearDataDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear All Data?'),
        content: const Text(
          'This will permanently delete all your progress, '
          'downloaded lessons, and settings. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
            ),
            onPressed: () async {
              Navigator.pop(dialogContext);
              try {
                final db = ref.read(databaseServiceProvider);
                final deviceService = ref.read(deviceServiceProvider);
                await db.clearAllData();
                await deviceService.deleteDeviceId();
              } catch (_) {}

              if (!context.mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const OnboardingScreen()),
                (route) => false,
              );
            },
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
  }
}
