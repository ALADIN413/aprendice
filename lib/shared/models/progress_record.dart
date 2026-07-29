import 'enums.dart';

class ProgressRecord {
  int? id;

  late String deviceUsageId;
  late String lessonItemId;
  late SkillType skillType;
  late int score;
  late DateTime recordedAt;
  bool syncedToServer = false;

  ProgressRecord();

  ProgressRecord.create({
    required this.deviceUsageId,
    required this.lessonItemId,
    required this.skillType,
    required this.score,
  }) : recordedAt = DateTime.now();
}
