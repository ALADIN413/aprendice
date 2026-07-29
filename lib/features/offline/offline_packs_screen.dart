import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class OfflinePacksScreen extends StatefulWidget {
  const OfflinePacksScreen({super.key});

  @override
  State<OfflinePacksScreen> createState() => _OfflinePacksScreenState();
}

class _OfflinePacksScreenState extends State<OfflinePacksScreen> {
  final List<Map<String, dynamic>> _availablePacks = [
    {
      'id': 'beginner_en_hi',
      'title': 'Beginner English-Hindi',
      'description': 'Essential vocabulary and phrases for beginners',
      'size': '45 MB',
      'level': 'A1',
      'downloaded': false,
    },
    {
      'id': 'intermediate_en_hi',
      'title': 'Intermediate English-Hindi',
      'description': 'Grammar patterns and conversational practice',
      'size': '68 MB',
      'level': 'A2-B1',
      'downloaded': false,
    },
    {
      'id': 'restaurant_scenarios',
      'title': 'Restaurant Roleplay Pack',
      'description': 'Complete restaurant scenarios with audio',
      'size': '32 MB',
      'level': 'A2',
      'downloaded': false,
    },
    {
      'id': 'pronunciation_en',
      'title': 'English Pronunciation',
      'description': 'Phoneme models and practice audio',
      'size': '28 MB',
      'level': 'All',
      'downloaded': false,
    },
  ];

  String? _downloadingId;

  Future<void> _downloadPack(String packId) async {
    setState(() {
      _downloadingId = packId;
    });

    // Simulate download
    for (int i = 0; i <= 100; i += 5) {
      await Future.delayed(const Duration(milliseconds: 100));
      if (!mounted) return;
    }

    setState(() {
      _downloadingId = null;
      final pack = _availablePacks.firstWhere((p) => p['id'] == packId);
      pack['downloaded'] = true;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pack downloaded successfully!'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  void _deletePack(String packId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Pack?'),
        content: const Text(
            'This will remove the downloaded content. You can re-download it later.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                final pack =
                    _availablePacks.firstWhere((p) => p['id'] == packId);
                pack['downloaded'] = false;
              });
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Offline Packs'),
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            child: const Card(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, size: 20),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Download lesson packs to practice without internet.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondaryLight,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _availablePacks.length,
              itemBuilder: (context, index) {
                final pack = _availablePacks[index];
                return _buildPackCard(pack);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPackCard(Map<String, dynamic> pack) {
    final isDownloaded = pack['downloaded'] as bool;
    final isDownloading = _downloadingId == pack['id'];

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: isDownloaded
                        ? AppColors.success.withAlpha(20)
                        : AppColors.primary.withAlpha(20),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isDownloaded ? Icons.check_circle : Icons.cloud_download,
                    color:
                        isDownloaded ? AppColors.success : AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pack['title'],
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withAlpha(20),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              pack['level'],
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            pack['size'],
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondaryLight,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              pack['description'],
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondaryLight,
              ),
            ),
            const SizedBox(height: 12),
            if (isDownloading)
              Column(
                children: [
                  LinearProgressIndicator(
                    value: 0.5,
                    backgroundColor: AppColors.primary.withAlpha(30),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Downloading...',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondaryLight,
                    ),
                  ),
                ],
              )
            else if (isDownloaded)
              Row(
                children: [
                  const Icon(Icons.check, color: AppColors.success, size: 16),
                  const SizedBox(width: 4),
                  const Text(
                    'Downloaded',
                    style: TextStyle(
                      color: AppColors.success,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => _deletePack(pack['id']),
                    child: const Text(
                      'Delete',
                      style: TextStyle(color: AppColors.error),
                    ),
                  ),
                ],
              )
            else
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _downloadPack(pack['id']),
                  icon: const Icon(Icons.download, size: 18),
                  label: const Text('Download'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
