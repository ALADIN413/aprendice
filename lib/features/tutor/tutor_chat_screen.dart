import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../core/di/service_locator.dart';

class TutorChatScreen extends ConsumerStatefulWidget {
  const TutorChatScreen({super.key});

  @override
  ConsumerState<TutorChatScreen> createState() => _TutorChatScreenState();
}

class _TutorChatScreenState extends ConsumerState<TutorChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<Map<String, dynamic>> _messages = [];
  bool _isTyping = false;
  bool _isRecording = false;
  bool _isSpeaking = false;

  @override
  void initState() {
    super.initState();
    _messages.add({
      'role': 'assistant',
      'content':
          "Hello! I'm your Aprendice tutor. I'll help you learn at your own pace. What would you like to practice today?",
      'timestamp': DateTime.now(),
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _messages.add({
        'role': 'user',
        'content': text,
        'timestamp': DateTime.now(),
      });
      _messageController.clear();
      _isTyping = true;
    });

    _scrollToBottom();

    try {
      final api = ref.read(apiServiceProvider);
      final db = ref.read(databaseServiceProvider);
      final deviceService = ref.read(deviceServiceProvider);

      final deviceId = await deviceService.getOrCreateDeviceId();
      final profile = await db.getDeviceProfile(deviceId);

      final skillLevels = profile?.skillLevels ?? {
        'listening': 1.0,
        'speaking': 1.0,
        'reading': 1.0,
        'writing': 1.0,
      };

      final conversationHistory = _messages
          .where((m) => m['role'] == 'user' || m['role'] == 'assistant')
          .take(20)
          .map((m) => {'role': m['role'] as String, 'content': m['content'] as String})
          .toList();

      final response = await api.sendTutorMessage(
        message: text,
        skillLevels: skillLevels,
        targetLanguage: profile?.targetLanguage ?? 'hi',
        nativeLanguage: profile?.nativeLanguage ?? 'en',
        conversationHistory: conversationHistory,
      );

      if (mounted) {
        setState(() {
          _messages.add({
            'role': 'assistant',
            'content': response['reply'] ?? _generateMockResponse(text),
            'timestamp': DateTime.now(),
          });
          _isTyping = false;
        });
        _scrollToBottom();
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _messages.add({
            'role': 'assistant',
            'content': _generateMockResponse(text),
            'timestamp': DateTime.now(),
          });
          _isTyping = false;
        });
        _scrollToBottom();
      }
    }
  }

  String _generateMockResponse(String input) {
    if (input.toLowerCase().contains('hello') ||
        input.toLowerCase().contains('hi')) {
      return 'Hello there! How are you feeling today? Would you like to practice conversation, learn some grammar, or work on pronunciation?';
    } else if (input.toLowerCase().contains('grammar')) {
      return "Great choice! Let's work on grammar. In your target language, sentence structure can be different from what you're used to. Would you like me to explain a specific grammar point?";
    } else if (input.toLowerCase().contains('pronunciation')) {
      return "Pronunciation practice is one of the best ways to improve! Try tapping the microphone icon and speaking a phrase. I'll help you with tips on how to improve.";
    }
    return "That's interesting! Tell me more about what you'd like to learn. I can help with vocabulary, grammar, conversation practice, or pronunciation.";
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _toggleRecording() async {
    final speechService = ref.read(speechServiceProvider);

    if (_isRecording) {
      await speechService.stopListening();
      if (mounted) setState(() => _isRecording = false);
    } else {
      setState(() => _isRecording = true);
      await speechService.startListening(
        onResult: (text, confidence) {
          _messageController.text = text;
          if (confidence > 0.8) {
            _sendMessage();
            if (mounted) setState(() => _isRecording = false);
          }
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_awesome, color: AppColors.primary),
            SizedBox(width: 8),
            Text('Aprendice Tutor'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length + (_isTyping ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == _messages.length) {
                  return _buildTypingIndicator();
                }
                final msg = _messages[index];
                return _buildMessageBubble(msg);
              },
            ),
          ),
          _buildInputArea(),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(Map<String, dynamic> message) {
    final isUser = message['role'] == 'user';
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        child: Column(
          crossAxisAlignment:
              isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isUser ? AppColors.primary : AppColors.surfaceLight,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(isUser ? 16 : 4),
                  bottomRight: Radius.circular(isUser ? 4 : 16),
                ),
              ),
              child: Text(
                message['content'] as String,
                style: TextStyle(
                  color: isUser ? Colors.white : AppColors.textPrimaryLight,
                  fontSize: 15,
                ),
              ),
            ),
            if (!isUser)
              Padding(
                padding: const EdgeInsets.only(top: 4, left: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: Icon(
                        _isSpeaking ? Icons.stop : Icons.volume_up,
                        size: 18,
                        color: AppColors.textSecondaryLight,
                      ),
                      onPressed: () async {
                        final speechService = ref.read(speechServiceProvider);
                        if (_isSpeaking) {
                          await speechService.stopSpeaking();
                          setState(() => _isSpeaking = false);
                        } else {
                          setState(() => _isSpeaking = true);
                          await speechService.speak(
                              message['content'] as String);
                          setState(() => _isSpeaking = false);
                        }
                      },
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.copy,
                        size: 18,
                        color: AppColors.textSecondaryLight,
                      ),
                      onPressed: () {},
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildDot(0),
            const SizedBox(width: 4),
            _buildDot(1),
            const SizedBox(width: 4),
            _buildDot(2),
          ],
        ),
      ),
    );
  }

  Widget _buildDot(int index) {
    return AnimatedContainer(
      duration: Duration(milliseconds: 300 + (index * 100)),
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        color: AppColors.primary.withAlpha(100 + (index * 50)),
        shape: BoxShape.circle,
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.backgroundLight,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.attach_file),
                      onPressed: () {},
                    ),
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        decoration: const InputDecoration(
                          hintText: 'Type your message...',
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 12),
                        ),
                        maxLines: null,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendMessage(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _toggleRecording,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _isRecording ? AppColors.error : AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _isRecording ? Icons.stop : Icons.mic,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.send),
              color: AppColors.primary,
              onPressed: _isTyping ? null : _sendMessage,
            ),
          ],
        ),
      ),
    );
  }
}
