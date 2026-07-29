import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/models/models.dart';
import 'roleplay_session_screen.dart';

class RoleplaySelectorScreen extends StatelessWidget {
  const RoleplaySelectorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scenarios = [
      _ScenarioData(
        'Airport Check-in',
        'Practice checking in at an airport and going through security',
        ScenarioCategory.airport,
        CefrLevel.a2,
        Icons.flight,
        AppColors.primary,
      ),
      _ScenarioData(
        'Restaurant Order',
        'Order food, ask about the menu, and handle the bill',
        ScenarioCategory.restaurant,
        CefrLevel.a2,
        Icons.restaurant,
        AppColors.secondary,
      ),
      _ScenarioData(
        'Job Interview',
        'Answer common interview questions and introduce yourself',
        ScenarioCategory.jobInterview,
        CefrLevel.b1,
        Icons.work,
        AppColors.accent,
      ),
      _ScenarioData(
        'Doctor Visit',
        'Describe symptoms and understand doctor instructions',
        ScenarioCategory.doctorVisit,
        CefrLevel.a2,
        Icons.local_hospital,
        AppColors.error,
      ),
      _ScenarioData(
        'Small Talk',
        'Casual conversations about weather, hobbies, and daily life',
        ScenarioCategory.smallTalk,
        CefrLevel.a1,
        Icons.chat,
        AppColors.success,
      ),
      _ScenarioData(
        'Shopping',
        'Ask for sizes, colors, prices, and bargain at a market',
        ScenarioCategory.shopping,
        CefrLevel.a2,
        Icons.shopping_bag,
        AppColors.warning,
      ),
      _ScenarioData(
        'Hotel Check-in',
        'Book a room, ask about amenities, and handle checkout',
        ScenarioCategory.hotelCheckIn,
        CefrLevel.a2,
        Icons.hotel,
        AppColors.primaryLight,
      ),
      _ScenarioData(
        'Phone Call',
        'Make appointments, leave messages, and handle phone etiquette',
        ScenarioCategory.phoneCall,
        CefrLevel.b1,
        Icons.phone,
        AppColors.secondary,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Roleplay Scenarios'),
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.85,
        ),
        itemCount: scenarios.length,
        itemBuilder: (context, index) {
          final scenario = scenarios[index];
          return _buildScenarioCard(context, scenario);
        },
      ),
    );
  }

  Widget _buildScenarioCard(BuildContext context, _ScenarioData scenario) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => RoleplaySessionScreen(
              scenarioTitle: scenario.title,
              category: scenario.category,
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: scenario.color.withAlpha(50)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: scenario.color.withAlpha(20),
                shape: BoxShape.circle,
              ),
              child: Icon(scenario.icon, color: scenario.color, size: 28),
            ),
            const SizedBox(height: 12),
            Text(
              scenario.title,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: scenario.color.withAlpha(20),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                scenario.cefrLevel.name.toUpperCase(),
                style: TextStyle(
                  fontSize: 11,
                  color: scenario.color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              scenario.description,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondaryLight,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _ScenarioData {
  final String title;
  final String description;
  final ScenarioCategory category;
  final CefrLevel cefrLevel;
  final IconData icon;
  final Color color;

  _ScenarioData(
    this.title,
    this.description,
    this.category,
    this.cefrLevel,
    this.icon,
    this.color,
  );
}
