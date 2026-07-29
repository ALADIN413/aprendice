import 'package:dio/dio.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../../core/config/app_config.dart';
import 'device_service.dart';
import '../models/models.dart';

class ApiService {
  late final Dio _dio;
  final DeviceService _deviceService;
  ApiService(this._deviceService) {
    _dio = Dio(BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 30),
      headers: {'Content-Type': 'application/json'},
    ));

    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final deviceId = await _deviceService.getOrCreateDeviceId();
        options.headers['X-Device-Id'] = deviceId;
        handler.next(options);
      },
      onError: (error, handler) async {
        if (_shouldRetry(error)) {
          final retryCount = error.requestOptions.extra['retryCount'] ?? 0;
          if (retryCount < 3) {
            await Future.delayed(Duration(seconds: (retryCount + 1) * 2));
            error.requestOptions.extra['retryCount'] = retryCount + 1;
            try {
              final response = await _dio.fetch(error.requestOptions);
              return handler.resolve(response);
            } on DioException catch (_) {}
          }
        }
        handler.next(error);
      },
    ));
  }

  Future<bool> get isConnected async {
    final results = await Connectivity().checkConnectivity();
    return results.any((r) => r != ConnectivityResult.none);
  }

  bool _shouldRetry(DioException error) {
    return error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.connectionError ||
        (error.response?.statusCode != null && error.response!.statusCode! >= 500);
  }

  // Device Registration
  Future<void> registerDevice({
    required String nativeLanguage,
    required String targetLanguage,
    required MotivationTag motivationTag,
  }) async {
    final deviceId = await _deviceService.getOrCreateDeviceId();
    try {
      await _dio.post('/v1/devices', data: {
        'device_id': deviceId,
        'native_language': nativeLanguage,
        'target_language': targetLanguage,
        'motivation_tag': motivationTag.name,
      });
    } on DioException catch (_) {
      // Offline: device will be registered on first sync
    }
  }

  // Placement
  Future<Map<String, double>> submitPlacementAnswers({
    required List<Map<String, dynamic>> answers,
  }) async {
    final response = await _dio.post('/v1/placement/answers', data: {
      'answers': answers,
    });
    return Map<String, double>.from(response.data['skill_levels'] ?? {});
  }

  // Tutor Chat
  Future<Map<String, dynamic>> sendTutorMessage({
    required String message,
    required Map<String, double> skillLevels,
    required String targetLanguage,
    required String nativeLanguage,
    List<Map<String, String>>? conversationHistory,
  }) async {
    final response = await _dio.post('/v1/tutor/message', data: {
      'message': message,
      'skill_levels': skillLevels,
      'target_language': targetLanguage,
      'native_language': nativeLanguage,
      'conversation_history': conversationHistory ?? [],
    });
    return response.data;
  }

  // Speech Scoring
  Future<Map<String, dynamic>> scorePronunciation({
    required List<int> audioBytes,
    required String expectedText,
    required String transcription,
    double confidence = 0.0,
  }) async {
    final formData = FormData.fromMap({
      'audio': MultipartFile.fromBytes(audioBytes, filename: 'recording.wav'),
      'expected_text': expectedText,
      'transcription': transcription,
      'confidence': confidence,
    });
    final response = await _dio.post('/v1/speech/score', data: formData);
    return response.data;
  }

  // Roleplay
  Future<List<Map<String, dynamic>>> getScenarios() async {
    final response = await _dio.get('/v1/roleplay/scenarios');
    return List<Map<String, dynamic>>.from(response.data['scenarios'] ?? []);
  }

  Future<Map<String, dynamic>> startRoleplaySession({
    required String scenarioId,
  }) async {
    final response = await _dio.post('/v1/roleplay/session', data: {
      'scenario_id': scenarioId,
    });
    return response.data;
  }

  Future<Map<String, dynamic>> submitRoleplayTurn({
    required String sessionId,
    required String utterance,
  }) async {
    final response = await _dio.post(
      '/v1/roleplay/session/$sessionId/turn',
      data: {'utterance': utterance},
    );
    return response.data;
  }

  Future<Map<String, dynamic>> endRoleplaySession({
    required String sessionId,
  }) async {
    final response =
        await _dio.post('/v1/roleplay/session/$sessionId/end');
    return response.data;
  }

  // Curriculum
  Future<Map<String, dynamic>> getFocusPlan() async {
    final response = await _dio.get('/v1/curriculum/focus-plan');
    return response.data;
  }

  // Lessons
  Future<List<Map<String, dynamic>>> getLessonList({
    String? cefrLevel,
    String? skillFocus,
  }) async {
    final params = <String, String>{};
    if (cefrLevel != null) params['cefr_level'] = cefrLevel;
    if (skillFocus != null) params['skill_focus'] = skillFocus;
    final response = await _dio.get('/v1/lessons', queryParameters: params);
    return List<Map<String, dynamic>>.from(response.data ?? []);
  }

  Future<Map<String, dynamic>> getLesson(String lessonId) async {
    final response = await _dio.get('/v1/lessons/$lessonId');
    return response.data;
  }

  // Progress Sync
  Future<void> syncProgress(List<Map<String, dynamic>> events) async {
    await _dio.post('/v1/progress/sync', data: {
      'events': events,
    });
  }

  Future<Map<String, dynamic>> getDashboard() async {
    final response = await _dio.get('/v1/progress/dashboard');
    return response.data;
  }

  // Pairing
  Future<String> generatePairingCode() async {
    final response = await _dio.post('/v1/pairing/generate');
    return response.data['code'] ?? '';
  }

  Future<void> redeemPairingCode(String code) async {
    await _dio.post('/v1/pairing/redeem', data: {'code': code});
  }
}
