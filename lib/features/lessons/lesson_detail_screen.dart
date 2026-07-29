import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../core/di/service_locator.dart';

class LessonDetailScreen extends ConsumerStatefulWidget {
  final String lessonId;
  final String title;

  const LessonDetailScreen({
    super.key,
    required this.lessonId,
    required this.title,
  });

  @override
  ConsumerState<LessonDetailScreen> createState() =>
      _LessonDetailScreenState();
}

class _LessonDetailScreenState extends ConsumerState<LessonDetailScreen> {
  List<Map<String, dynamic>> _items = [];
  bool _isLoading = true;
  String? _error;
  int _currentIndex = 0;
  bool _isCompleted = false;
  bool _isRecording = false;
  bool _isSpeaking = false;
  final TextEditingController _answerController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadLesson();
  }

  @override
  void dispose() {
    _answerController.dispose();
    super.dispose();
  }

  Future<void> _loadLesson() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final api = ref.read(apiServiceProvider);
      final data = await api.getLesson(widget.lessonId);
      final items = List<Map<String, dynamic>>.from(data['items'] ?? []);
      items.sort(
          (a, b) => (a['order_index'] ?? 0).compareTo(b['order_index'] ?? 0));
      if (mounted) {
        setState(() {
          _items = items;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = 'Failed to load lesson: $e';
        });
      }
    }
  }

  void _nextItem() {
    if (_currentIndex < _items.length - 1) {
      setState(() {
        _currentIndex++;
        _answerController.clear();
      });
    } else {
      setState(() => _isCompleted = true);
    }
  }

  void _checkAnswer() {
    final userAnswer = _answerController.text.trim().toLowerCase();
    final correctAnswer =
        (_items[_currentIndex]['answer_key'] as String? ?? '').toLowerCase();

    if (userAnswer == correctAnswer) {
      _nextItem();
    } else if (userAnswer.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Not quite right. Try again!'),
          backgroundColor: AppColors.warning,
        ),
      );
    }
  }

  Future<void> _speakPrompt() async {
    final prompt = _items[_currentIndex]['prompt'] as String? ?? '';
    if (prompt.isEmpty) return;

    final speechService = ref.read(speechServiceProvider);
    setState(() => _isSpeaking = true);
    await speechService.speak(prompt);
    if (mounted) setState(() => _isSpeaking = false);
  }

  Future<void> _recordAnswer() async {
    final speechService = ref.read(speechServiceProvider);

    if (_isRecording) {
      await speechService.stopRecording();
      await speechService.stopListening();
      if (mounted) {
        setState(() => _isRecording = false);
        _nextItem();
      }
    } else {
      final path = await speechService.startRecording();
      if (path == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Microphone permission denied'),
              backgroundColor: AppColors.error,
            ),
          );
        }
        return;
      }
      await speechService.startListening(
        onResult: (text, confidence) {
          _answerController.text = text;
        },
      );
      if (mounted) setState(() => _isRecording = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          if (!_isLoading && _items.isNotEmpty && !_isCompleted)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  '${_currentIndex + 1}/${_items.length}',
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading lesson...'),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: AppColors.error),
              const SizedBox(height: 16),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _loadLesson,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (_isCompleted) {
      return _buildCompletedView();
    }

    if (_items.isEmpty) {
      return const Center(
        child: Text('No items in this lesson.'),
      );
    }

    return _buildExerciseView();
  }

  Widget _buildCompletedView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: AppColors.success.withAlpha(20),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle,
                size: 60,
                color: AppColors.success,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Lesson Complete!',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'You completed all ${_items.length} exercises.',
              style: const TextStyle(color: AppColors.textSecondaryLight),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Back to Lessons'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExerciseView() {
    final item = _items[_currentIndex];
    final prompt = item['prompt'] as String? ?? '';
    final contentType = item['content_type'] as String? ?? 'text';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LinearProgressIndicator(
            value: (_currentIndex + 1) / _items.length,
            backgroundColor: AppColors.primary.withAlpha(30),
            valueColor: const AlwaysStoppedAnimation(AppColors.primary),
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withAlpha(20),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Exercise ${_currentIndex + 1}',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    prompt,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  IconButton(
                    icon: Icon(
                      _isSpeaking ? Icons.stop : Icons.volume_up,
                      color: AppColors.primary,
                      size: 32,
                    ),
                    onPressed: _speakPrompt,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (contentType == 'text')
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Type your answer:',
                      style:
                          TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _answerController,
                      decoration: InputDecoration(
                        hintText: 'Type here...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _checkAnswer(),
                    ),
                  ],
                ),
              ),
            )
          else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text(
                      'Speak your answer:',
                      style:
                          TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    const SizedBox(height: 16),
                    GestureDetector(
                      onTap: _recordAnswer,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: _isRecording ? 80 : 64,
                        height: _isRecording ? 80 : 64,
                        decoration: BoxDecoration(
                          color: _isRecording
                              ? AppColors.error
                              : AppColors.primary,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: (_isRecording
                                      ? AppColors.error
                                      : AppColors.primary)
                                  .withAlpha(60),
                              blurRadius: _isRecording ? 16 : 8,
                            ),
                          ],
                        ),
                        child: Icon(
                          _isRecording ? Icons.stop : Icons.mic,
                          color: Colors.white,
                          size: _isRecording ? 32 : 28,
                        ),
                      ),
                    ),
                    if (_answerController.text.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          '"${_answerController.text}"',
                          style: const TextStyle(
                            fontStyle: FontStyle.italic,
                            color: AppColors.textSecondaryLight,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 20),
          if (contentType == 'text')
            ElevatedButton(
              onPressed: _answerController.text.trim().isEmpty ? null : _checkAnswer,
              child: const Text('Check Answer'),
            )
          else
            ElevatedButton(
              onPressed: _isRecording ? null : _nextItem,
              child: const Text('Skip / Next'),
            ),
          if (contentType != 'text')
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: TextButton(
                onPressed: _nextItem,
                child: const Text('Skip this exercise'),
              ),
            ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
