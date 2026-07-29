class SessionLog {
  int? id;

  late String sessionId;
  late String deviceId;
  String? scenarioId;
  late String sessionType;
  late int turnCount;
  int? fluencyScore;
  late DateTime startedAt;
  DateTime? endedAt;
  bool syncedToServer = false;

  List<SessionTurn> turns = [];

  SessionLog();
}

class SessionTurn {
  int? id;

  late String sessionId;
  late String role;
  late String content;
  late DateTime timestamp;

  SessionTurn();
}
