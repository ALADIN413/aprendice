class AppConfig {
  AppConfig._();

  static const String appName = 'Aprendice';
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.168.33.69:9000',
  );

  static const int maxConversationTurns = 20;
  static const int transcriptRetentionDays = 30;
  static const int placementQuestionCount = 7;

  static const Duration syncRetryDelay = Duration(seconds: 30);
  static const Duration sessionTimeout = Duration(minutes: 30);

  static const double minOnDeviceConfidence = 0.75;
  static const double speechRateMin = 0.5;
  static const double speechRateMax = 1.5;
}
