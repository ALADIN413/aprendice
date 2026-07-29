import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../shared/services/device_service.dart';
import '../../shared/services/database_service.dart';
import '../../shared/services/api_service.dart';
import '../../shared/services/sync_service.dart';
import '../../shared/services/speech_service.dart';
import '../../shared/models/models.dart';

final deviceServiceProvider = Provider<DeviceService>((ref) {
  return DeviceService();
});

final databaseServiceProvider = Provider<DatabaseService>((ref) {
  final db = DatabaseService();
  return db;
});

final apiServiceProvider = Provider<ApiService>((ref) {
  return ApiService(
    ref.read(deviceServiceProvider),
  );
});

final syncServiceProvider = Provider<SyncService>((ref) {
  return SyncService(
    ref.read(apiServiceProvider),
    ref.read(databaseServiceProvider),
  );
});

final speechServiceProvider = Provider<SpeechService>((ref) {
  return SpeechService();
});

final isOnboardedProvider = FutureProvider<bool>((ref) async {
  try {
    final deviceService = ref.read(deviceServiceProvider);
    final db = ref.read(databaseServiceProvider);
    await db.init();
    final deviceId = await deviceService.getOrCreateDeviceId();
    final profile = await db.getDeviceProfile(deviceId);
    return profile?.isOnboarded ?? false;
  } catch (_) {
    return false;
  }
});

final currentDeviceProvider = FutureProvider<DeviceProfile?>((ref) async {
  try {
    final deviceService = ref.read(deviceServiceProvider);
    final db = ref.read(databaseServiceProvider);
    final deviceId = await deviceService.getOrCreateDeviceId();
    return await db.getDeviceProfile(deviceId);
  } catch (_) {
    return null;
  }
});

Future<void> initServices() async {
  final db = DatabaseService();
  await db.init();
}
