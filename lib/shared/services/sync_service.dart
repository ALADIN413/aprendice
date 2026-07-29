import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../models/models.dart';
import 'api_service.dart';
import 'database_service.dart';

class SyncService {
  final ApiService _api;
  final DatabaseService _db;
  Timer? _syncTimer;
  StreamSubscription? _connectivitySubscription;

  SyncService(this._api, this._db);

  void startWatching() {
    _connectivitySubscription =
        Connectivity().onConnectivityChanged.listen((results) {
      if (results.any((r) => r != ConnectivityResult.none)) {
        syncPendingEvents();
      }
    });

    _syncTimer = Timer.periodic(
      const Duration(minutes: 5),
      (_) => syncPendingEvents(),
    );
  }

  void stopWatching() {
    _syncTimer?.cancel();
    _connectivitySubscription?.cancel();
  }

  Future<void> syncPendingEvents() async {
    if (!await _api.isConnected) return;

    final pendingEvents = await _db.getPendingSyncEvents();
    if (pendingEvents.isEmpty) return;

    final batchPayload = <Map<String, dynamic>>[];
    final eventIds = <int>[];

    for (final event in pendingEvents) {
      batchPayload.add({
        'event_uuid': event.eventUuid,
        'event_type': event.eventType,
        'payload': event.payloadJson,
        'created_at': event.createdAt.toIso8601String(),
      });
      if (event.id != null) eventIds.add(event.id!);
    }

    try {
      await _api.syncProgress(batchPayload);
      await _db.markProgressSynced(eventIds);
      for (final id in eventIds) {
        await _db.updateSyncEventStatus(id, SyncStatus.synced, 0);
      }
    } catch (e) {
      for (final event in pendingEvents) {
        if (event.id == null) continue;
        final newRetryCount = event.retryCount + 1;
        final status =
            newRetryCount >= 5 ? SyncStatus.failed : SyncStatus.pending;
        await _db.updateSyncEventStatus(
            event.id!, status, newRetryCount);
      }
    }
  }

  Future<void> queueEvent({
    required String eventType,
    required Map<String, dynamic> payload,
  }) async {
    final event = SyncEvent.create(
      eventType: eventType,
      payloadJson: payload.toString(),
    );
    await _db.saveSyncEvent(event);

    if (await _api.isConnected) {
      syncPendingEvents();
    }
  }

  void dispose() {
    stopWatching();
  }
}
