import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class RoleplaySummaryScreen extends StatelessWidget {
  final String scenarioTitle;
  final int turnCount;
  final Duration duration;
  final List<Map<String, String>> conversationHistory;

  const RoleplaySummaryScreen({
    super.key,
    required this.scenarioTitle,
    required this.turnCount,
    required this.duration,
    required this.conversationHistory,
  });

  @override
  Widget build(BuildContext context) {
    final fluencyScore = 70 + (turnCount * 2).clamp(0, 25);
    final vocabUsed = (turnCount * 4.5).toInt().clamp(10, 50);
    final corrections = turnCount > 4 ? 2 : 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Session Summary'),
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _buildScenarioHeader(),
            const SizedBox(height: 24),
            _buildScoreCards(fluencyScore, vocabUsed, corrections),
            const SizedBox(height: 24),
            _buildConversationReview(),
            const SizedBox(height: 24),
            _buildSuggestions(),
            const SizedBox(height: 24),
            _buildActions(context),
          ],
        ),
      ),
    );
  }

  Widget _buildScenarioHeader() {
    return Column(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: AppColors.success.withAlpha(20),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.check_circle,
            color: AppColors.success,
            size: 48,
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Well Done!',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: AppColors.success,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          scenarioTitle,
          style: const TextStyle(
            fontSize: 16,
            color: AppColors.textSecondaryLight,
          ),
        ),
      ],
    );
  }

  Widget _buildScoreCards(int fluency, int vocab, int corrections) {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            'Fluency',
            '$fluency%',
            Icons.speed,
            AppColors.primary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            'Vocabulary',
            '$vocab words',
            Icons.menu_book,
            AppColors.secondary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            'Mistakes',
            '$corrections',
            Icons.edit_note,
            corrections > 0 ? AppColors.warning : AppColors.success,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
      String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondaryLight,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConversationReview() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Conversation Review',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 12),
            ...conversationHistory.take(8).map((msg) {
              final isNpc = msg['role'] == 'npc';
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: isNpc
                            ? AppColors.secondary.withAlpha(20)
                            : AppColors.primary.withAlpha(20),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isNpc ? Icons.person : Icons.record_voice_over,
                        size: 14,
                        color:
                            isNpc ? AppColors.secondary : AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        msg['content']!,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              );
            }),
            if (conversationHistory.length > 8)
              Text(
                '+ ${conversationHistory.length - 8} more turns',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondaryLight,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestions() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Suggestions',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 12),
            _buildSuggestion(
              'Practice more restaurant vocabulary',
              Icons.restaurant,
            ),
            const SizedBox(height: 8),
            _buildSuggestion(
              'Try the "Shopping" scenario next',
              Icons.shopping_bag,
            ),
            const SizedBox(height: 8),
            _buildSuggestion(
              'Work on polite expressions',
              Icons.sentiment_satisfied,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestion(String text, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 14),
          ),
        ),
      ],
    );
  }

  Widget _buildActions(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () {
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
            child: const Text('Back to Home'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: const Text('Try Again'),
          ),
        ),
      ],
    );
  }
}
