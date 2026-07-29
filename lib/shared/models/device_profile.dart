import 'enums.dart';

class DeviceProfile {
  int? id;

  late String deviceId;
  late String nativeLanguage;
  late String targetLanguage;
  late MotivationTag motivationTag;

  late Map<String, double> skillLevels;

  late DateTime createdAt;
  DateTime? lastActiveAt;
  bool isOnboarded = false;

  DeviceProfile();

  double getSkillLevel(SkillType skill) {
    return skillLevels[skill.name] ?? 1.0;
  }

  void updateSkillLevel(SkillType skill, double level) {
    skillLevels[skill.name] = level.clamp(0.0, 10.0);
  }
}
