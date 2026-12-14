import 'dart:convert';

import '../models/user_model.dart';
import '../utils/json.dart';
import 'local_storage.dart';

/// Caches the signed in user so the app can open without a network round trip.
class UserStorage {
  UserStorage(this._local);

  static const String _key = 'caretaker.user';

  final LocalStorage _local;

  Future<UserModel?> read() async {
    final raw = await _local.read(_key);
    if (raw == null) return null;
    try {
      return UserModel.fromJson(asJson(jsonDecode(raw)));
    } catch (_) {
      return null;
    }
  }

  Future<void> save(UserModel user) =>
      _local.write(_key, jsonEncode(user.toJson()));

  Future<void> clear() => _local.delete(_key);
}
