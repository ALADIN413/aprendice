import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../models/models.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._();
  factory DatabaseService() => _instance;
  DatabaseService._();

  bool _useInMemory = false;
  bool _initialized = false;
  bool get initialized => _initialized;
  bool get useInMemory => _useInMemory;

  final Map<String, List<Map<String, dynamic>>> _tables = {};
  dynamic _database;

  Future<void> init() async {
    if (_initialized) return;
    if (kIsWeb) {
      _useInMemory = true;
      _initialized = true;
      return;
    }
    try {
      final dir = await getApplicationDocumentsDirectory();
      _database = await openDatabase(
          '${dir.path}/aprendice.db',
        version: 1,
        onCreate: (db, version) async {
          final tables = [
            'CREATE TABLE device_profiles (id INTEGER PRIMARY KEY AUTOINCREMENT, device_id TEXT UNIQUE NOT NULL, native_language TEXT NOT NULL, target_language TEXT NOT NULL, motivation_tag TEXT NOT NULL, skill_levels TEXT NOT NULL, created_at TEXT NOT NULL, last_active_at TEXT, is_onboarded INTEGER NOT NULL DEFAULT 0)',
            'CREATE TABLE progress_records (id INTEGER PRIMARY KEY AUTOINCREMENT, device_usage_id TEXT NOT NULL, lesson_item_id TEXT NOT NULL, skill_type TEXT NOT NULL, score INTEGER NOT NULL, recorded_at TEXT NOT NULL, synced_to_server INTEGER NOT NULL DEFAULT 0)',
            'CREATE TABLE lessons (id INTEGER PRIMARY KEY AUTOINCREMENT, lesson_id TEXT UNIQUE NOT NULL, title TEXT NOT NULL, description TEXT NOT NULL, cefr_level TEXT NOT NULL, skill_focus TEXT NOT NULL, is_downloaded INTEGER NOT NULL DEFAULT 0, downloaded_at TEXT, local_path TEXT, created_at TEXT NOT NULL)',
            'CREATE TABLE lesson_items (id INTEGER PRIMARY KEY AUTOINCREMENT, item_id TEXT UNIQUE NOT NULL, lesson_id TEXT NOT NULL, content_type TEXT NOT NULL, prompt TEXT NOT NULL, answer_key TEXT NOT NULL, audio_url TEXT, local_audio_path TEXT, order_index INTEGER NOT NULL)',
            'CREATE TABLE roleplay_scenarios (id INTEGER PRIMARY KEY AUTOINCREMENT, scenario_id TEXT UNIQUE NOT NULL, title TEXT NOT NULL, description TEXT NOT NULL, category TEXT NOT NULL, cefr_level TEXT NOT NULL, branch_script_json TEXT NOT NULL)',
            'CREATE TABLE roleplay_sessions (id INTEGER PRIMARY KEY AUTOINCREMENT, session_id TEXT NOT NULL, scenario_id TEXT NOT NULL, device_id TEXT NOT NULL, fluency_score INTEGER NOT NULL, started_at TEXT NOT NULL, ended_at TEXT, synced_to_server INTEGER NOT NULL DEFAULT 0)',
            'CREATE TABLE roleplay_turns (id INTEGER PRIMARY KEY AUTOINCREMENT, session_id TEXT NOT NULL, speaker TEXT NOT NULL, utterance TEXT NOT NULL, timestamp TEXT NOT NULL, correction_note TEXT)',
            'CREATE TABLE session_logs (id INTEGER PRIMARY KEY AUTOINCREMENT, session_id TEXT NOT NULL, device_id TEXT NOT NULL, scenario_id TEXT, session_type TEXT NOT NULL, turn_count INTEGER NOT NULL, fluency_score INTEGER, started_at TEXT NOT NULL, ended_at TEXT, synced_to_server INTEGER NOT NULL DEFAULT 0)',
            'CREATE TABLE session_turns (id INTEGER PRIMARY KEY AUTOINCREMENT, session_id TEXT NOT NULL, role TEXT NOT NULL, content TEXT NOT NULL, timestamp TEXT NOT NULL)',
            'CREATE TABLE offline_packs (id INTEGER PRIMARY KEY AUTOINCREMENT, pack_id TEXT NOT NULL, lesson_id TEXT NOT NULL, device_id TEXT NOT NULL, downloaded_at TEXT NOT NULL, local_path TEXT NOT NULL, size_bytes INTEGER NOT NULL)',
            'CREATE TABLE sync_events (id INTEGER PRIMARY KEY AUTOINCREMENT, event_uuid TEXT UNIQUE NOT NULL, event_type TEXT NOT NULL, payload_json TEXT NOT NULL, created_at TEXT NOT NULL, status TEXT NOT NULL DEFAULT \'pending\', retry_count INTEGER NOT NULL DEFAULT 0, last_attempt_at TEXT)',
            'CREATE TABLE pairing_codes (id INTEGER PRIMARY KEY AUTOINCREMENT, code TEXT UNIQUE NOT NULL, device_id TEXT NOT NULL, created_at TEXT NOT NULL, expires_at TEXT NOT NULL)',
          ];
          for (final sql in tables) {
            await db.execute(sql);
          }
        },
      );
    } catch (_) {
      _useInMemory = true;
    }
    _initialized = true;
  }

  Future<void> close() async {
    if (_database != null) {
      await _database.close();
    }
  }

  Future<void> clearAllData() async {
    if (_useInMemory) {
      _tables.clear();
      return;
    }
    if (_database == null) return;
    final tables = [
      'device_profiles',
      'progress_records',
      'lessons',
      'lesson_items',
      'roleplay_scenarios',
      'roleplay_sessions',
      'roleplay_turns',
      'session_logs',
      'session_turns',
      'offline_packs',
      'sync_events',
      'pairing_codes',
    ];
    for (final table in tables) {
      await _database.delete(table);
    }
    _initialized = false;
    _database = null;
    await init();
  }

  // In-memory insert helper
  int _insertIntoTable(String table, Map<String, dynamic> data) {
    final rows = _tables[table] ??= [];
    final id = rows.length + 1;
    data['id'] = id;
    rows.add(data);
    return id;
  }

  List<Map<String, dynamic>> _queryTable(String table,
      {String? where, List<dynamic>? whereArgs, int? limit}) {
    var rows = _tables[table] ?? [];
    if (where != null && whereArgs != null) {
      final field = where.split(' = ?').first;
      rows = rows.where((r) => r[field]?.toString() == whereArgs[0].toString()).toList();
    }
    if (limit != null && rows.length > limit) {
      rows = rows.sublist(0, limit);
    }
    return rows;
  }

  void _updateInTable(String table, Map<String, dynamic> data,
      {required String where, required List<dynamic> whereArgs}) {
    final rows = _tables[table] ?? [];
    final field = where.split(' = ?').first;
    for (final row in rows) {
      if (row[field]?.toString() == whereArgs[0].toString()) {
        row.addAll(data);
      }
    }
  }

  // --- Device Profile ---
  Future<DeviceProfile?> getDeviceProfile(String deviceId) async {
    if (_useInMemory) {
      final rows = _queryTable('device_profiles',
          where: 'device_id = ?', whereArgs: [deviceId], limit: 1);
      if (rows.isEmpty) return null;
      return _deviceProfileFromMap(rows.first);
    }
    final rows = await _database.query('device_profiles',
        where: 'device_id = ?', whereArgs: [deviceId], limit: 1);
    if (rows.isEmpty) return null;
    return _deviceProfileFromMap(rows.first);
  }

  Future<void> saveDeviceProfile(DeviceProfile profile) async {
    final data = _deviceProfileToMap(profile);
    if (_useInMemory) {
      profile.id = _insertIntoTable('device_profiles', data);
      return;
    }
    if (profile.id != null) data['id'] = profile.id;
    profile.id = await _database.insert('device_profiles', data,
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // --- Progress Records ---
  Future<List<ProgressRecord>> getProgressForDevice(String deviceId) async {
    if (_useInMemory) {
      return _queryTable('progress_records',
              where: 'device_usage_id = ?', whereArgs: [deviceId])
          .map(_progressRecordFromMap)
          .toList();
    }
    final rows = await _database.query('progress_records',
        where: 'device_usage_id = ?', whereArgs: [deviceId]);
    return rows.map(_progressRecordFromMap).toList();
  }

  Future<void> saveProgressRecord(ProgressRecord record) async {
    final data = _progressRecordToMap(record);
    if (_useInMemory) {
      record.id = _insertIntoTable('progress_records', data);
      return;
    }
    record.id = await _database.insert('progress_records', data);
  }

  Future<List<ProgressRecord>> getUnsyncedProgress() async {
    if (_useInMemory) {
      return _queryTable('progress_records',
              where: 'synced_to_server = ?', whereArgs: [0])
          .map(_progressRecordFromMap)
          .toList();
    }
    final rows = await _database.query('progress_records',
        where: 'synced_to_server = 0');
    return rows.map(_progressRecordFromMap).toList();
  }

  Future<void> markProgressSynced(List<int> ids) async {
    for (final id in ids) {
      if (_useInMemory) {
        _updateInTable('progress_records', {'synced_to_server': 1},
            where: 'id = ?', whereArgs: [id]);
        continue;
      }
      await _database.update('progress_records', {'synced_to_server': 1},
          where: 'id = ?', whereArgs: [id]);
    }
  }

  // --- Lessons ---
  Future<List<Lesson>> getLessons() async {
    if (_useInMemory) {
      return (_tables['lessons'] ?? []).map(_lessonFromMap).toList();
    }
    final rows = await _database.query('lessons');
    return rows.map(_lessonFromMap).toList();
  }

  Future<Lesson?> getLessonById(String lessonId) async {
    if (_useInMemory) {
      final rows = _queryTable('lessons',
          where: 'lesson_id = ?', whereArgs: [lessonId], limit: 1);
      if (rows.isEmpty) return null;
      return _lessonFromMap(rows.first);
    }
    final rows = await _database.query('lessons',
        where: 'lesson_id = ?', whereArgs: [lessonId], limit: 1);
    if (rows.isEmpty) return null;
    return _lessonFromMap(rows.first);
  }

  Future<void> saveLesson(Lesson lesson) async {
    final data = _lessonToMap(lesson);
    if (_useInMemory) {
      lesson.id = _insertIntoTable('lessons', data);
      return;
    }
    lesson.id = await _database.insert('lessons', data, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // --- Offline Packs ---
  Future<List<OfflinePack>> getOfflinePacks(String deviceId) async {
    if (_useInMemory) {
      return _queryTable('offline_packs',
              where: 'device_id = ?', whereArgs: [deviceId])
          .map(_offlinePackFromMap)
          .toList();
    }
    final rows = await _database.query('offline_packs',
        where: 'device_id = ?', whereArgs: [deviceId]);
    return rows.map(_offlinePackFromMap).toList();
  }

  Future<void> saveOfflinePack(OfflinePack pack) async {
    final data = _offlinePackToMap(pack);
    if (_useInMemory) {
      pack.id = _insertIntoTable('offline_packs', data);
      return;
    }
    pack.id = await _database.insert('offline_packs', data);
  }

  // --- Sync Events ---
  Future<List<SyncEvent>> getPendingSyncEvents() async {
    if (_useInMemory) {
      return _queryTable('sync_events',
              where: 'status = ?', whereArgs: ['pending'])
          .map(_syncEventFromMap)
          .toList();
    }
    final rows = await _database.query('sync_events',
        where: 'status = ?', whereArgs: ['pending']);
    return rows.map(_syncEventFromMap).toList();
  }

  Future<void> saveSyncEvent(SyncEvent event) async {
    final data = _syncEventToMap(event);
    if (_useInMemory) {
      event.id = _insertIntoTable('sync_events', data);
      return;
    }
    event.id = await _database.insert('sync_events', data);
  }

  Future<void> updateSyncEventStatus(
      int id, SyncStatus status, int retryCount) async {
    if (_useInMemory) {
      _updateInTable('sync_events', {
        'status': status.name,
        'retry_count': retryCount,
        'last_attempt_at': DateTime.now().toIso8601String(),
      }, where: 'id = ?', whereArgs: [id]);
      return;
    }
    await _database.update('sync_events', {
      'status': status.name,
      'retry_count': retryCount,
      'last_attempt_at': DateTime.now().toIso8601String(),
    }, where: 'id = ?', whereArgs: [id]);
  }

  // --- Session Logs ---
  Future<void> saveSessionLog(SessionLog log) async {
    final data = _sessionLogToMap(log);
    if (_useInMemory) {
      log.id = _insertIntoTable('session_logs', data);
      return;
    }
    log.id = await _database.insert('session_logs', data);
  }

  // --- Roleplay ---
  Future<List<RoleplayScenario>> getScenarios() async {
    if (_useInMemory) {
      return (_tables['roleplay_scenarios'] ?? [])
          .map(_scenarioFromMap)
          .toList();
    }
    final rows = await _database.query('roleplay_scenarios');
    return rows.map(_scenarioFromMap).toList();
  }

  Future<void> saveRoleplaySession(RoleplaySession session) async {
    final data = _roleplaySessionToMap(session);
    if (_useInMemory) {
      session.id = _insertIntoTable('roleplay_sessions', data);
      return;
    }
    session.id = await _database.insert('roleplay_sessions', data);
  }

  // --- Mapping helpers ---
  DeviceProfile _deviceProfileFromMap(Map<String, dynamic> m) {
    final p = DeviceProfile()
      ..id = m['id'] as int?
      ..deviceId = m['device_id'] as String
      ..nativeLanguage = m['native_language'] as String
      ..targetLanguage = m['target_language'] as String
      ..motivationTag = MotivationTag.values
          .firstWhere((e) => e.name == m['motivation_tag'])
      ..skillLevels =
          Map<String, double>.from(jsonDecode(m['skill_levels'] as String))
      ..createdAt = DateTime.parse(m['created_at'] as String)
      ..isOnboarded = (m['is_onboarded'] as int) == 1;
    if (m['last_active_at'] != null) {
      p.lastActiveAt = DateTime.parse(m['last_active_at'] as String);
    }
    return p;
  }

  Map<String, dynamic> _deviceProfileToMap(DeviceProfile p) => {
        'device_id': p.deviceId,
        'native_language': p.nativeLanguage,
        'target_language': p.targetLanguage,
        'motivation_tag': p.motivationTag.name,
        'skill_levels': jsonEncode(p.skillLevels),
        'created_at': p.createdAt.toIso8601String(),
        'last_active_at': p.lastActiveAt?.toIso8601String(),
        'is_onboarded': p.isOnboarded ? 1 : 0,
      };

  ProgressRecord _progressRecordFromMap(Map<String, dynamic> m) =>
      ProgressRecord()
        ..id = m['id'] as int?
        ..deviceUsageId = m['device_usage_id'] as String
        ..lessonItemId = m['lesson_item_id'] as String
        ..skillType =
            SkillType.values.firstWhere((e) => e.name == m['skill_type'])
        ..score = m['score'] as int
        ..recordedAt = DateTime.parse(m['recorded_at'] as String)
        ..syncedToServer = (m['synced_to_server'] as int) == 1;

  Map<String, dynamic> _progressRecordToMap(ProgressRecord r) => {
        'device_usage_id': r.deviceUsageId,
        'lesson_item_id': r.lessonItemId,
        'skill_type': r.skillType.name,
        'score': r.score,
        'recorded_at': r.recordedAt.toIso8601String(),
        'synced_to_server': r.syncedToServer ? 1 : 0,
      };

  Lesson _lessonFromMap(Map<String, dynamic> m) => Lesson()
    ..id = m['id'] as int?
    ..lessonId = m['lesson_id'] as String
    ..title = m['title'] as String
    ..description = m['description'] as String
    ..cefrLevel =
        CefrLevel.values.firstWhere((e) => e.name == m['cefr_level'])
    ..skillFocus =
        SkillType.values.firstWhere((e) => e.name == m['skill_focus'])
    ..isDownloaded = (m['is_downloaded'] as int) == 1
    ..createdAt = DateTime.parse(m['created_at'] as String);

  Map<String, dynamic> _lessonToMap(Lesson l) => {
        'lesson_id': l.lessonId,
        'title': l.title,
        'description': l.description,
        'cefr_level': l.cefrLevel.name,
        'skill_focus': l.skillFocus.name,
        'is_downloaded': l.isDownloaded ? 1 : 0,
        'created_at': l.createdAt.toIso8601String(),
      };

  OfflinePack _offlinePackFromMap(Map<String, dynamic> m) => OfflinePack()
    ..id = m['id'] as int?
    ..packId = m['pack_id'] as String
    ..lessonId = m['lesson_id'] as String
    ..deviceId = m['device_id'] as String
    ..downloadedAt = DateTime.parse(m['downloaded_at'] as String)
    ..localPath = m['local_path'] as String
    ..sizeBytes = m['size_bytes'] as int;

  Map<String, dynamic> _offlinePackToMap(OfflinePack p) => {
        'pack_id': p.packId,
        'lesson_id': p.lessonId,
        'device_id': p.deviceId,
        'downloaded_at': p.downloadedAt.toIso8601String(),
        'local_path': p.localPath,
        'size_bytes': p.sizeBytes,
      };

  SyncEvent _syncEventFromMap(Map<String, dynamic> m) => SyncEvent()
    ..id = m['id'] as int?
    ..eventUuid = m['event_uuid'] as String
    ..eventType = m['event_type'] as String
    ..payloadJson = m['payload_json'] as String
    ..createdAt = DateTime.parse(m['created_at'] as String)
    ..status = SyncStatus.values.firstWhere((e) => e.name == m['status'])
    ..retryCount = m['retry_count'] as int;

  Map<String, dynamic> _syncEventToMap(SyncEvent e) => {
        'event_uuid': e.eventUuid,
        'event_type': e.eventType,
        'payload_json': e.payloadJson,
        'created_at': e.createdAt.toIso8601String(),
        'status': e.status.name,
        'retry_count': e.retryCount,
      };

  Map<String, dynamic> _sessionLogToMap(SessionLog l) => {
        'session_id': l.sessionId,
        'device_id': l.deviceId,
        'scenario_id': l.scenarioId,
        'session_type': l.sessionType,
        'turn_count': l.turnCount,
        'fluency_score': l.fluencyScore,
        'started_at': l.startedAt.toIso8601String(),
        'ended_at': l.endedAt?.toIso8601String(),
        'synced_to_server': l.syncedToServer ? 1 : 0,
      };

  RoleplayScenario _scenarioFromMap(Map<String, dynamic> m) =>
      RoleplayScenario()
        ..id = m['id'] as int?
        ..scenarioId = m['scenario_id'] as String
        ..title = m['title'] as String
        ..description = m['description'] as String
        ..category = ScenarioCategory.values
            .firstWhere((e) => e.name == m['category'])
        ..cefrLevel = CefrLevel.values
            .firstWhere((e) => e.name == m['cefr_level'])
        ..branchScriptJson = m['branch_script_json'] as String;

  Map<String, dynamic> _roleplaySessionToMap(RoleplaySession s) => {
        'session_id': s.sessionId,
        'scenario_id': s.scenarioId,
        'device_id': s.deviceId,
        'fluency_score': s.fluencyScore,
        'started_at': s.startedAt.toIso8601String(),
        'ended_at': s.endedAt?.toIso8601String(),
        'synced_to_server': s.syncedToServer ? 1 : 0,
      };
}
