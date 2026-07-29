import 'enums.dart';

class OfflinePack {
  int? id;

  late String packId;
  late String lessonId;
  late String deviceId;
  late DateTime downloadedAt;
  late String localPath;
  late int sizeBytes;

  OfflinePack();
}

class SyncEvent {
  int? id;

  late String eventUuid;
  late String eventType;
  late String payloadJson;
  late DateTime createdAt;
  late SyncStatus status;
  int retryCount = 0;
  DateTime? lastAttemptAt;

  SyncEvent();

  SyncEvent.create({
    required this.eventType,
    required this.payloadJson,
  })  : eventUuid = _generateUuid(),
        status = SyncStatus.pending,
        createdAt = DateTime.now();

  static String _generateUuid() {
    return '${DateTime.now().millisecondsSinceEpoch}-${DateTime.now().microsecond}';
  }
}
