import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Key/value storage backed by the platform secure store.
class LocalStorage {
  LocalStorage([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  final Map<String, String> _memory = <String, String>{};

  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: key) ?? _memory[key];
    } catch (_) {
      return _memory[key];
    }
  }

  Future<void> write(String key, String value) async {
    _memory[key] = value;
    try {
      await _storage.write(key: key, value: value);
    } catch (_) {
      // The value stays in memory for this run (e.g. insecure web origin).
    }
  }

  Future<void> delete(String key) async {
    _memory.remove(key);
    try {
      await _storage.delete(key: key);
    } catch (_) {}
  }
}
