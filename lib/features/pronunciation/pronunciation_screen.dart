import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../core/di/service_locator.dart';

class PronunciationScreen extends ConsumerStatefulWidget {
  const PronunciationScreen({super.key});

  @override
  ConsumerState<PronunciationScreen> createState() =>
      _PronunciationScreenState();
}

class _PronunciationScreenState extends ConsumerState<PronunciationScreen> {
  bool _isRecording = false;
  bool _isScoring = false;
  bool _hasResult = false;
  int _score = 0;
  String _targetPhrase = 'Hello, how are you today?';
  String _transcription = '';
  String _feedback = '';
  final List<Map<String, dynamic>> _phonemeFeedback = [];
  double _playbackSpeed = 1.0;

  final List<String> _practicePhrases = [
    'Hello, how are you today?',
    'Nice to meet you.',
    'Where is the nearest restaurant?',
    'I would like to order coffee, please.',
    'Thank you very much for your help.',
    'Can you repeat that, please?',
    'My name is...',
    'I am learning your language.',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(speechServiceProvider).ensureInitialized();
    });
  }

  Future<void> _toggleRecording() async {
    final speechService = ref.read(speechServiceProvider);

    if (_isRecording) {
      final audioBytes = await speechService.stopRecording();
      await speechService.stopListening();
      if (!mounted) return;

      if (audioBytes == null || audioBytes.length < 1000) {
        setState(() => _isRecording = false);
        _showNoVoiceDialog();
        return;
      }

      setState(() {
        _isRecording = false;
        _isScoring = true;
      });

      try {
        final api = ref.read(apiServiceProvider);
        final result = await api.scorePronunciation(
          audioBytes: audioBytes,
          expectedText: _targetPhrase,
          transcription: _transcription.isNotEmpty ? _transcription : _targetPhrase,
          confidence: 0.8,
        );

        if (mounted) {
          setState(() {
            _isScoring = false;
            _hasResult = true;
            _score = result['overall_score'] as int? ?? 0;
            _feedback = result['feedback'] as String? ?? '';
            _phonemeFeedback.clear();
            final phonemes = result['phoneme_scores'] as List<dynamic>? ?? [];
            for (final p in phonemes) {
              if (p is Map<String, dynamic>) {
                _phonemeFeedback.add(p);
              }
            }
          });
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isScoring = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Scoring failed: $e'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    } else {
      final path = await speechService.startRecording();
      if (path == null) {
        if (mounted) {
          _showPermissionErrorDialog();
        }
        return;
      }

      _transcription = '';
      await speechService.startListening(
        onResult: (text, confidence) {
          _transcription = text;
        },
      );

      if (mounted) {
        setState(() => _isRecording = true);
      }
    }
  }

  void _showNoVoiceDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon:
            const Icon(Icons.mic_off, color: AppColors.warning, size: 48),
        title: const Text('No voice detected'),
        content: const Text(
          'It seems like you didn\'t say anything.\n'
          'Tap the mic and try saying the phrase out loud.',
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showPermissionErrorDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon:
            const Icon(Icons.mic_off, color: AppColors.error, size: 48),
        title: const Text('Microphone access denied'),
        content: const Text(
          'Aprendice needs microphone access to score your pronunciation.\n'
          'Please grant permission in your device settings.',
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _changePhrase() {
    final currentIndex = _practicePhrases.indexOf(_targetPhrase);
    final nextIndex = (currentIndex + 1) % _practicePhrases.length;
    setState(() {
      _targetPhrase = _practicePhrases[nextIndex];
      _hasResult = false;
      _score = 0;
      _transcription = '';
      _feedback = '';
      _phonemeFeedback.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pronunciation'),
        actions: [
          PopupMenuButton<double>(
            icon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.speed, size: 20),
                const SizedBox(width: 4),
                Text('${_playbackSpeed}x'),
              ],
            ),
            onSelected: (speed) {
              setState(() => _playbackSpeed = speed);
              ref.read(speechServiceProvider).setSpeechRate(speed);
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 0.5, child: Text('0.5x')),
              const PopupMenuItem(value: 0.75, child: Text('0.75x')),
              const PopupMenuItem(
                  value: 1.0, child: Text('1.0x (Normal)')),
              const PopupMenuItem(value: 1.25, child: Text('1.25x')),
              const PopupMenuItem(value: 1.5, child: Text('1.5x')),
            ],
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTargetPhrase(),
            const SizedBox(height: 24),
            _buildRecordButton(),
            if (_transcription.isNotEmpty && !_isRecording)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        const Icon(Icons.hearing, size: 18, color: AppColors.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'You said: "$_transcription"',
                            style: const TextStyle(
                              color: AppColors.textSecondaryLight,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            if (_isScoring)
              const Padding(
                padding: EdgeInsets.only(top: 24),
                child: Center(
                  child: Column(
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 12),
                      Text('Analyzing your pronunciation...'),
                    ],
                  ),
                ),
              ),
            if (_hasResult && !_isScoring) ...[
              const SizedBox(height: 24),
              _buildScoreCard(),
              if (_feedback.isNotEmpty) ...[
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.info_outline, size: 18, color: AppColors.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _feedback,
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              _buildPhonemeFeedback(),
              const SizedBox(height: 20),
              _buildActions(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTargetPhrase() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Text(
              'Say this phrase:',
              style: TextStyle(
                color: AppColors.textSecondaryLight,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _targetPhrase,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.volume_up),
                  color: AppColors.primary,
                  onPressed: () {
                    ref.read(speechServiceProvider).speak(_targetPhrase);
                  },
                ),
                const SizedBox(width: 16),
                TextButton.icon(
                  onPressed: _isRecording || _isScoring ? null : _changePhrase,
                  icon: const Icon(Icons.swap_horiz, size: 18),
                  label: const Text('Change phrase'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecordButton() {
    return Center(
      child: GestureDetector(
        onTap: _isScoring ? null : _toggleRecording,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: _isRecording ? 100 : 80,
          height: _isRecording ? 100 : 80,
          decoration: BoxDecoration(
            color: _isRecording ? AppColors.error : AppColors.primary,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: (_isRecording ? AppColors.error : AppColors.primary)
                    .withAlpha(80),
                blurRadius: _isRecording ? 20 : 10,
                spreadRadius: _isRecording ? 5 : 2,
              ),
            ],
          ),
          child: Icon(
            _isRecording ? Icons.stop : Icons.mic,
            color: Colors.white,
            size: _isRecording ? 40 : 36,
          ),
        ),
      ),
    );
  }

  Widget _buildScoreCard() {
    Color scoreColor;
    String scoreLabel;
    if (_score >= 85) {
      scoreColor = AppColors.success;
      scoreLabel = 'Excellent!';
    } else if (_score >= 70) {
      scoreColor = AppColors.primary;
      scoreLabel = 'Good Job!';
    } else {
      scoreColor = AppColors.warning;
      scoreLabel = 'Keep Practicing';
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 120,
                  height: 120,
                  child: CircularProgressIndicator(
                    value: _score / 100,
                    strokeWidth: 8,
                    backgroundColor: AppColors.primary.withAlpha(30),
                    valueColor: AlwaysStoppedAnimation(scoreColor),
                  ),
                ),
                Column(
                  children: [
                    Text(
                      '$_score',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: scoreColor,
                      ),
                    ),
                    const Text(
                      '/100',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondaryLight,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              scoreLabel,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: scoreColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhonemeFeedback() {
    if (_phonemeFeedback.isEmpty) return const SizedBox();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Word-by-word feedback',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _phonemeFeedback.map((phoneme) {
                final score = (phoneme['score'] as num?)?.toInt() ?? 0;
                final word = phoneme['word'] as String? ?? '';
                final status = phoneme['status'] as String? ?? 'partial';
                final color = status == 'correct'
                    ? AppColors.phonemeCorrect
                    : status == 'partial'
                        ? AppColors.phonemePartial
                        : AppColors.phonemeIncorrect;

                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: color.withAlpha(20),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: color.withAlpha(100)),
                  ),
                  child: Column(
                    children: [
                      Text(
                        word,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: color,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$score%',
                        style: TextStyle(
                          fontSize: 11,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _buildLegendDot(AppColors.phonemeCorrect, 'Good'),
                const SizedBox(width: 16),
                _buildLegendDot(AppColors.phonemePartial, 'Partial'),
                const SizedBox(width: 16),
                _buildLegendDot(AppColors.phonemeIncorrect, 'Needs work'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  Widget _buildActions() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _isRecording || _isScoring ? null : _toggleRecording,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: _isRecording || _isScoring ? null : _changePhrase,
            icon: const Icon(Icons.arrow_forward),
            label: const Text('Next'),
          ),
        ),
      ],
    );
  }
}
