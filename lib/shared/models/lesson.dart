import 'enums.dart';

class Lesson {
  int? id;

  late String lessonId;
  late String title;
  late String description;
  late CefrLevel cefrLevel;
  late SkillType skillFocus;
  late bool isDownloaded;
  DateTime? downloadedAt;
  String? localPath;

  late DateTime createdAt;

  List<LessonItem> items = [];

  Lesson();
}

class LessonItem {
  int? id;

  late String itemId;
  late String lessonId;
  late ContentType contentType;
  late String prompt;
  late String answerKey;
  String? audioUrl;
  String? localAudioPath;
  late int orderIndex;

  LessonItem();
}
