import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

class DeviceService {
  static final DeviceService _instance = DeviceService._();
  factory DeviceService() => _instance;
  DeviceService._();

  static const _fileName = 'aprendice_device_id.txt';
  String? _cachedDeviceId;

  Future<File> get _file async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$_fileName');
  }

  Future<String> getOrCreateDeviceId() async {
    if (_cachedDeviceId != null) return _cachedDeviceId!;

    try {
      final f = await _file;
      if (await f.exists()) {
        final id = (await f.readAsString()).trim();
        if (id.isNotEmpty) {
          _cachedDeviceId = id;
          return id;
        }
      }
    } catch (_) {}

    final newId = const Uuid().v4();

    try {
      final f = await _file;
      await f.writeAsString(newId);
    } catch (_) {}

    _cachedDeviceId = newId;
    return newId;
  }

  Future<bool> hasDeviceId() async {
    if (_cachedDeviceId != null) return true;
    try {
      final id = await getOrCreateDeviceId();
      return id.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<void> deleteDeviceId() async {
    try {
      final f = await _file;
      if (await f.exists()) await f.delete();
    } catch (_) {}
    _cachedDeviceId = null;
  }
}
