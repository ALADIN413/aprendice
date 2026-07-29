enum SkillType { listening, speaking, reading, writing }

enum CefrLevel {
  a1,
  a2,
  b1,
  b2,
  c1,
  c2,
}

CefrLevel parseCefr(String level) {
  return CefrLevel.values.firstWhere(
    (e) => e.name.toUpperCase() == level.toUpperCase(),
    orElse: () => CefrLevel.a1,
  );
}

enum MotivationTag { exam, travel, career, casual }

enum ContentType { text, audio, image, quiz }

enum SyncStatus { pending, synced, failed }

enum ScenarioCategory {
  airport,
  restaurant,
  jobInterview,
  doctorVisit,
  smallTalk,
  shopping,
  hotelCheckIn,
  phoneCall,
}
