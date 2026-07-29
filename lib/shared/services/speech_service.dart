import 'dart:async';
import 'dart:io';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';

class SpeechService {
  final SpeechToText _speechToText = SpeechToText();
  final FlutterTts _flutterTts = FlutterTts();
  final AudioRecorder _recorder = AudioRecorder();

  bool _isInitialized = false;
  bool _isListening = false;

  double _speechRate = 0.8;
  String _currentLanguage = 'en-US';

  bool get isListening => _isListening;
  bool get isInitialized => _isInitialized;
  double get speechRate => _speechRate;

  Future<void> ensureInitialized({String language = 'en-US'}) async {
    if (_isInitialized) return;
    await init(language: language);
  }

  Future<void> init({String language = 'en-US'}) async {
    _currentLanguage = language;
    await _speechToText.initialize(
      onError: (error) => _isListening = false,
      onStatus: (status) {
        if (status == 'notListening' || status == 'done') {
          _isListening = false;
        }
      },
    );

    await _flutterTts.setLanguage(_currentLanguage);
    await _flutterTts.setSpeechRate(_speechRate);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);

    _isInitialized = true;
  }

  Future<void> startListening({
    required Function(String text, double confidence) onResult,
  }) async {
    await ensureInitialized();
    if (!_isInitialized || _isListening) return;

    _isListening = true;
    await _speechToText.listen(
      onResult: (result) {
        if (result.recognizedWords.isNotEmpty) {
          onResult(result.recognizedWords, result.confidence);
        }
      },
      listenOptions: SpeechListenOptions(
        localeId: _currentLanguage,
        listenMode: ListenMode.dictation,
        cancelOnError: true,
      ),
    );
  }

  Future<void> stopListening() async {
    _isListening = false;
    await _speechToText.stop();
  }

  Future<String?> startRecording() async {
    if (!await _recorder.hasPermission()) return null;

    final dir = await getTemporaryDirectory();
    final path =
        '${dir.path}/recording_${DateTime.now().millisecondsSinceEpoch}.wav';

    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.wav,
        numChannels: 1,
        sampleRate: 16000,
      ),
      path: path,
    );

    return path;
  }

  Future<List<int>?> stopRecording() async {
    final path = await _recorder.stop();
    if (path == null) return null;

    final file = File(path);
    final bytes = await file.readAsBytes();
    await file.delete();
    return bytes;
  }

  Future<void> speak(String text) async {
    await ensureInitialized();
    await _flutterTts.speak(text);
  }

  Future<void> stopSpeaking() async {
    await _flutterTts.stop();
  }

  void setSpeechRate(double rate) {
    _speechRate = rate;
    _flutterTts.setSpeechRate(rate);
  }

  void setLanguage(String languageCode) {
    _currentLanguage = languageCode;
    if (_isInitialized) _flutterTts.setLanguage(languageCode);
  }

  Future<void> dispose() async {
    await _speechToText.stop();
    await _flutterTts.stop();
    await _recorder.dispose();
  }
}
