import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/models/models.dart';
import '../../core/di/service_locator.dart';
import '../home/home_screen.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentStep = 0;
  bool _isLoading = false;

  String _selectedNativeLanguage = 'en';
  String _selectedTargetLanguage = 'hi';
  MotivationTag _selectedMotivation = MotivationTag.casual;
  final List<Map<String, dynamic>> _placementAnswers = [];

  static const int _totalSteps = 4;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_currentStep < _totalSteps - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _completeOnboarding();
    }
  }

  void _skipStep() {
    _nextStep();
  }

  Future<void> _completeOnboarding() async {
    setState(() => _isLoading = true);

    try {
      final deviceService = ref.read(deviceServiceProvider);
      final db = ref.read(databaseServiceProvider);

      await db.init();
      final deviceId = await deviceService.getOrCreateDeviceId();

      final profile = DeviceProfile()
        ..deviceId = deviceId
        ..nativeLanguage = _selectedNativeLanguage
        ..targetLanguage = _selectedTargetLanguage
        ..motivationTag = _selectedMotivation
        ..skillLevels = {
          'listening': 1.0,
          'speaking': 1.0,
          'reading': 1.0,
          'writing': 1.0,
        }
        ..createdAt = DateTime.now()
        ..isOnboarded = true;

      await db.saveDeviceProfile(profile);

      try {
        final api = ref.read(apiServiceProvider);
        if (await api.isConnected.timeout(const Duration(seconds: 3))) {
          await api.registerDevice(
            nativeLanguage: _selectedNativeLanguage,
            targetLanguage: _selectedTargetLanguage,
            motivationTag: _selectedMotivation,
          );
        }
      } catch (_) {}

      if (mounted) {
        ref.invalidate(isOnboardedProvider);
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      }
    } catch (_) {
      if (mounted) {
        ref.invalidate(isOnboardedProvider);
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildProgressBar(),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (index) {
                  setState(() => _currentStep = index);
                },
                children: [
                  _buildWelcomeStep(),
                  _buildLanguageStep(),
                  _buildMotivationStep(),
                  _buildPlacementStep(),
                ],
              ),
            ),
            _buildBottomActions(),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressBar() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: List.generate(_totalSteps, (index) {
          return Expanded(
            child: Container(
              height: 4,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color: index <= _currentStep
                    ? AppColors.primary
                    : AppColors.primary.withAlpha(50),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildWelcomeStep() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.secondary],
              ),
              borderRadius: BorderRadius.circular(30),
            ),
            child: const Icon(
              Icons.auto_awesome,
              size: 60,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 32),
          Text(
            'Welcome to Aprendice',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            'Your AI-powered language learning companion.\nNo sign-up required — start learning in seconds.',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppColors.textSecondaryLight,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 48),
          ElevatedButton(
            onPressed: _nextStep,
            child: const Text('Get Started'),
          ),
        ],
      ),
    );
  }

  Widget _buildLanguageStep() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Choose your languages',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'What language do you already know\nand what do you want to learn?',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondaryLight,
                ),
          ),
          const SizedBox(height: 32),
          _buildLanguageSelector(
            label: 'I already know',
            selected: _selectedNativeLanguage,
            onChanged: (val) => setState(() => _selectedNativeLanguage = val),
          ),
          const SizedBox(height: 24),
          _buildLanguageSelector(
            label: 'I want to learn',
            selected: _selectedTargetLanguage,
            onChanged: (val) => setState(() => _selectedTargetLanguage = val),
          ),
        ],
      ),
    );
  }

  Widget _buildLanguageSelector({
    required String label,
    required String selected,
    required ValueChanged<String> onChanged,
  }) {
    final languages = {
      'en': 'English',
      'hi': 'Hindi',
      'ta': 'Tamil',
      'es': 'Spanish',
      'fr': 'French',
      'de': 'German',
      'ja': 'Japanese',
      'ko': 'Korean',
      'zh': 'Chinese (Mandarin)',
      'ar': 'Arabic',
      'pt': 'Portuguese',
      'bn': 'Bengali',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: AppColors.backgroundLight,
            borderRadius: BorderRadius.circular(12),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: selected,
              isExpanded: true,
              items: languages.entries
                  .map((e) => DropdownMenuItem(
                        value: e.key,
                        child: Text(e.value),
                      ))
                  .toList(),
              onChanged: (val) {
                if (val != null) onChanged(val);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMotivationStep() {
    final motivations = [
      (MotivationTag.exam, 'Exam Preparation', 'IELTS, TOEFL, DELE, etc.', Icons.school),
      (MotivationTag.travel, 'Travel', 'Communicate while traveling', Icons.flight),
      (MotivationTag.career, 'Career Growth', 'Professional language skills', Icons.work),
      (MotivationTag.casual, 'Casual Learning', 'Learn for fun and culture', Icons.emoji_emotions),
    ];

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "What's your goal?",
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            "We'll customize your learning path",
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondaryLight,
                ),
          ),
          const SizedBox(height: 32),
          ...motivations.map((m) => _buildMotivationCard(m.$1, m.$2, m.$3, m.$4)),
        ],
      ),
    );
  }

  Widget _buildMotivationCard(
    MotivationTag tag,
    String title,
    String subtitle,
    IconData icon,
  ) {
    final isSelected = _selectedMotivation == tag;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: () => setState(() => _selectedMotivation = tag),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primary.withAlpha(20)
                : AppColors.surfaceLight,
            border: Border.all(
              color: isSelected ? AppColors.primary : Colors.grey.shade200,
              width: isSelected ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primary
                      : AppColors.primary.withAlpha(30),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: isSelected ? Colors.white : AppColors.primary,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.textPrimaryLight,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondaryLight,
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                const Icon(Icons.check_circle, color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlacementStep() {
    final questions = [
      {
        'question': 'How would you describe your current level?',
        'options': ['Complete Beginner', 'Basic Knowledge', 'Intermediate', 'Advanced'],
        'scores': [0, 1, 2, 3],
      },
      {
        'question': 'Can you introduce yourself in the target language?',
        'options': ['Not at all', 'A few words', 'Simple sentences', 'Confidently'],
        'scores': [0, 1, 2, 3],
      },
      {
        'question': 'How well do you understand written text?',
        'options': ['Nothing', 'Basic words', 'Simple texts', 'Most content'],
        'scores': [0, 1, 2, 3],
      },
    ];

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Quick skill check',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Help us understand your level (3 quick questions)',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondaryLight,
                ),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: List.generate(questions.length, (index) {
                  final q = questions[index];
                  final selectedAnswer = _placementAnswers
                      .where((a) => a['question_index'] == index)
                      .map((a) => a['answer_index'] as int)
                      .firstOrNull;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            q['question'] as String,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ...(q['options'] as List<String>).map((option) {
                            final optionIndex =
                                (q['options'] as List<String>).indexOf(option);
                            final isSelected = selectedAnswer == optionIndex;
                            return InkWell(
                              onTap: () {
                                setState(() {
                                  _placementAnswers.removeWhere(
                                      (a) => a['question_index'] == index);
                                  _placementAnswers.add({
                                    'question_index': index,
                                    'answer_index': optionIndex,
                                    'score': (q['scores'] as List)[optionIndex],
                                  });
                                });
                              },
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppColors.primary.withAlpha(20)
                                      : AppColors.backgroundLight,
                                  border: Border.all(
                                    color: isSelected
                                        ? AppColors.primary
                                        : Colors.grey.shade200,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      isSelected
                                          ? Icons.radio_button_checked
                                          : Icons.radio_button_unchecked,
                                      color: isSelected
                                          ? AppColors.primary
                                          : Colors.grey,
                                    ),
                                    const SizedBox(width: 12),
                                    Text(option),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActions() {
    final isLastStep = _currentStep == _totalSteps - 1;
    final allAnswered = _placementAnswers.length >= 3;
    final answersCount = _placementAnswers.length;
    final canProceed = !isLastStep || allAnswered;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isLastStep && !allAnswered)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'Answer all 3 questions to continue ($answersCount/3)',
                style: const TextStyle(
                  color: AppColors.textSecondaryLight,
                  fontSize: 13,
                ),
              ),
            ),
          Row(
            children: [
              if (_currentStep > 0 && _currentStep < _totalSteps - 1)
                Expanded(
                  child: OutlinedButton(
                    onPressed: _skipStep,
                    child: const Text('Skip'),
                  ),
                ),
              if (_currentStep > 0) const SizedBox(width: 12),
              Expanded(
                flex: _currentStep == 0 ? 1 : 2,
                child: ElevatedButton(
                  onPressed: _isLoading
                      ? null
                      : canProceed
                          ? _nextStep
                          : null,
                  child: _isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          _currentStep == _totalSteps - 1
                              ? 'Start Learning'
                              : 'Continue',
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
