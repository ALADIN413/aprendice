import 'dart:convert';
import 'enums.dart';

class RoleplayScenario {
  int? id;

  late String scenarioId;
  late String title;
  late String description;
  late ScenarioCategory category;
  late CefrLevel cefrLevel;
  late String branchScriptJson;

  RoleplayScenario();

  Map<String, dynamic> get branchScript =>
      jsonDecode(branchScriptJson) as Map<String, dynamic>;
}

class RoleplaySession {
  int? id;

  late String sessionId;
  late String scenarioId;
  late String deviceId;
  late int fluencyScore;
  late DateTime startedAt;
  DateTime? endedAt;
  late bool syncedToServer;

  List<RoleplayTurn> turns = [];

  RoleplaySession();
}

class RoleplayTurn {
  int? id;

  late String sessionId;
  late String speaker;
  late String utterance;
  late DateTime timestamp;
  String? correctionNote;

  RoleplayTurn();
}
