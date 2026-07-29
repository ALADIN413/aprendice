import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/models/models.dart';
import '../../core/di/service_locator.dart';
import 'roleplay_summary_screen.dart';

class RoleplaySessionScreen extends ConsumerStatefulWidget {
  final String scenarioTitle;
  final ScenarioCategory category;

  const RoleplaySessionScreen({
    super.key,
    required this.scenarioTitle,
    required this.category,
  });

  @override
  ConsumerState<RoleplaySessionScreen> createState() =>
      _RoleplaySessionScreenState();
}

class _RoleplaySessionScreenState
    extends ConsumerState<RoleplaySessionScreen> {
  final List<Map<String, String>> _conversationHistory = [];
  final TextEditingController _inputController = TextEditingController();
  bool _isNpcTyping = false;
  bool _isRecording = false;
  bool _isSessionActive = true;
  int _turnCount = 0;
  late DateTime _sessionStart;

  @override
  void initState() {
    super.initState();
    _sessionStart = DateTime.now();
    _addNpcMessage(_getScenarioGreeting());
  }

  String _getScenarioGreeting() {
    switch (widget.category) {
      case ScenarioCategory.airport:
        return 'Welcome to the airport check-in desk. How can I help you today? Where are you flying to?';
      case ScenarioCategory.restaurant:
        return 'Good evening! Welcome to La Maison. Do you have a reservation, or would you like a table for two?';
      case ScenarioCategory.jobInterview:
        return 'Good morning! Thank you for coming in today. Please, have a seat. Can you start by telling me about yourself?';
      case ScenarioCategory.doctorVisit:
        return "Hello! I'm Dr. Smith. What seems to be the problem today? When did your symptoms start?";
      case ScenarioCategory.smallTalk:
        return "Hey there! Nice weather we're having today, isn't it? Have you been up to anything interesting lately?";
      case ScenarioCategory.shopping:
        return 'Welcome to the store! Feel free to look around. Can I help you find something specific?';
      case ScenarioCategory.hotelCheckIn:
        return 'Good afternoon! Welcome to Grand Hotel. Do you have a reservation with us?';
      case ScenarioCategory.phoneCall:
        return 'Hello, this is ABC Company. How may I direct your call?';
    }
  }

  void _addNpcMessage(String message) {
    setState(() {
      _conversationHistory.add({'role': 'npc', 'content': message});
      _turnCount++;
    });
  }

  void _addUserMessage(String message) {
    setState(() {
      _conversationHistory.add({'role': 'user', 'content': message});
    });
  }

  Future<void> _sendMessage() async {
    final text = _inputController.text.trim();
    if (text.isEmpty || !_isSessionActive) return;

    _addUserMessage(text);
    _inputController.clear();

    setState(() => _isNpcTyping = true);

    // Simulate NPC response (will be replaced with actual AI)
    await Future.delayed(const Duration(seconds: 2));

    if (mounted) {
      final response = _generateNpcResponse(text);
      _addNpcMessage(response);
      setState(() => _isNpcTyping = false);

      if (_turnCount >= 12) {
        _endSession();
      }
    }
  }

  String _generateNpcResponse(String userInput) {
    final lower = userInput.toLowerCase();

    if (lower.contains('yes') || lower.contains('sure')) {
      return 'Great! Let me help you with that. Can you tell me more details?';
    } else if (lower.contains('no') || lower.contains('nope')) {
      return 'No problem at all. Is there anything else I can help you with?';
    } else if (lower.contains('thank')) {
      return "You're very welcome! Is there anything else you need?";
    } else if (lower.contains('help')) {
      return "Of course! I'm here to help. What specifically do you need assistance with?";
    }
    return 'I understand. Could you tell me a bit more about that? I want to make sure I help you correctly.';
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
          _inputController.text = text;
          if (confidence > 0.8) {
            _sendMessage();
            if (mounted) setState(() => _isRecording = false);
          }
        },
      );
    }
  }

  void _endSession() {
    setState(() => _isSessionActive = false);
    final duration = DateTime.now().difference(_sessionStart);

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => RoleplaySummaryScreen(
          scenarioTitle: widget.scenarioTitle,
          turnCount: _turnCount,
          duration: duration,
          conversationHistory: _conversationHistory,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.scenarioTitle),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _isSessionActive
                      ? AppColors.success.withAlpha(20)
                      : AppColors.error.withAlpha(20),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Turn ${(_turnCount / 2).ceil()}',
                  style: TextStyle(
                    color: _isSessionActive
                        ? AppColors.success
                        : AppColors.error,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _conversationHistory.length + (_isNpcTyping ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == _conversationHistory.length) {
                  return _buildTypingIndicator();
                }
                final msg = _conversationHistory[index];
                return _buildChatBubble(msg);
              },
            ),
          ),
          if (_isSessionActive) _buildInputArea(),
        ],
      ),
    );
  }

  Widget _buildChatBubble(Map<String, String> message) {
    final isNpc = message['role'] == 'npc';
    return Align(
      alignment: isNpc ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        child: Column(
          crossAxisAlignment:
              isNpc ? CrossAxisAlignment.start : CrossAxisAlignment.end,
          children: [
            if (isNpc)
              const Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: Text(
                  'NPC',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondaryLight,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isNpc ? AppColors.secondary : AppColors.primary,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(isNpc ? 16 : 4),
                  bottomRight: Radius.circular(isNpc ? 4 : 16),
                ),
              ),
              child: Text(
                message['content']!,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                ),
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
          color: AppColors.secondary,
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
        color: Colors.white.withAlpha(150),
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
              child: TextField(
                controller: _inputController,
                decoration: InputDecoration(
                  hintText: 'Type your response...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: AppColors.backgroundLight,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                ),
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _toggleRecording,
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _isRecording ? AppColors.error : AppColors.secondary,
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
              color: AppColors.secondary,
              onPressed: _isNpcTyping ? null : _sendMessage,
            ),
          ],
        ),
      ),
    );
  }
}
