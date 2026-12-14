import 'local_storage.dart';

/// Where the JWT pair is kept.
abstract class TokenStore {
  Future<String?> readAccess();
  Future<String?> readRefresh();
  Future<void> save({required String access, required String refresh});
  Future<void> clear();
}

class TokenStorage implements TokenStore {
  TokenStorage(this._local);

  static const String _accessKey = 'caretaker.access';
  static const String _refreshKey = 'caretaker.refresh';

  final LocalStorage _local;

  @override
  Future<String?> readAccess() => _local.read(_accessKey);

  @override
  Future<String?> readRefresh() => _local.read(_refreshKey);

  @override
  Future<void> save({required String access, required String refresh}) async {
    await _local.write(_accessKey, access);
    await _local.write(_refreshKey, refresh);
  }

  @override
  Future<void> clear() async {
    await _local.delete(_accessKey);
    await _local.delete(_refreshKey);
  }
}
