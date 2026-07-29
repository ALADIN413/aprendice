import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_theme.dart';
import '../../core/di/service_locator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PairingScreen extends ConsumerStatefulWidget {
  const PairingScreen({super.key});

  @override
  ConsumerState<PairingScreen> createState() => _PairingScreenState();
}

class _PairingScreenState extends ConsumerState<PairingScreen> {
  bool _isGenerating = false;
  String? _generatedCode;
  final TextEditingController _redeemController = TextEditingController();
  bool _isRedeeming = false;

  @override
  void dispose() {
    _redeemController.dispose();
    super.dispose();
  }

  Future<void> _generateCode() async {
    setState(() => _isGenerating = true);

    try {
      final api = ref.read(apiServiceProvider);
      final code = await api.generatePairingCode();
      if (mounted) {
        setState(() {
          _isGenerating = false;
          _generatedCode = code.isNotEmpty ? code : null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isGenerating = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to generate code. Check your connection.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _redeemCode() async {
    final code = _redeemController.text.trim().toUpperCase();
    if (code.length != 6) return;

    setState(() => _isRedeeming = true);

    try {
      final api = ref.read(apiServiceProvider);
      await api.redeemPairingCode(code);

      if (mounted) {
        setState(() => _isRedeeming = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Devices paired successfully! Profile synced.'),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.pop(context);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isRedeeming = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invalid or expired code. Please try again.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Device Pairing'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInfoCard(),
            const SizedBox(height: 32),
            _buildGenerateSection(),
            const SizedBox(height: 32),
            _buildRedeemSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard() {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              Icons.info_outline,
              color: AppColors.primary,
            ),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Pairing codes let you sync your progress across devices. '
                'Codes expire after 7 days.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondaryLight,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGenerateSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Generate a Code',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Generate a code on this device, then enter it on your other device.',
          style: TextStyle(
            color: AppColors.textSecondaryLight,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 16),
        if (_generatedCode != null)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.primary.withAlpha(10),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.primary.withAlpha(50),
              ),
            ),
            child: Column(
              children: [
                Text(
                  _generatedCode!,
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 8,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Expires in 7 days',
                  style: TextStyle(
                    color: AppColors.textSecondaryLight,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: () {
                    Clipboard.setData(
                        ClipboardData(text: _generatedCode!));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Code copied to clipboard'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.copy, size: 18),
                  label: const Text('Copy Code'),
                ),
              ],
            ),
          )
        else
          ElevatedButton.icon(
            onPressed: _isGenerating ? null : _generateCode,
            icon: _isGenerating
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.qr_code),
            label: Text(_isGenerating ? 'Generating...' : 'Generate Code'),
          ),
      ],
    );
  }

  Widget _buildRedeemSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Redeem a Code',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Enter a code from another device to sync your progress.',
          style: TextStyle(
            color: AppColors.textSecondaryLight,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _redeemController,
          textCapitalization: TextCapitalization.characters,
          maxLength: 6,
          style: const TextStyle(
            fontSize: 20,
            letterSpacing: 6,
            fontWeight: FontWeight.w600,
          ),
          textAlign: TextAlign.center,
          decoration: const InputDecoration(
            hintText: 'XXXXXX',
            counterText: '',
          ),
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: (_isRedeeming || _redeemController.text.length != 6)
              ? null
              : _redeemCode,
          icon: _isRedeeming
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.link),
          label: Text(_isRedeeming ? 'Redeeming...' : 'Redeem Code'),
        ),
      ],
    );
  }
}
