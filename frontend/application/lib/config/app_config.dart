/// App wide configuration. Override the backend address at run/build time:
/// flutter run --dart-define=BASE_URL=http://192.168.1.10:8000
class AppConfig {
  AppConfig._();

  static const String baseUrl =
      String.fromEnvironment('BASE_URL', defaultValue: 'http://192.168.31.7:8000');

  /// Web push only: Firebase Console > Project settings > Cloud Messaging >
  /// Web Push certificates > Key pair. Override with
  /// --dart-define=FIREBASE_VAPID_KEY=...
  static const String firebaseVapidKey = String.fromEnvironment(
      'FIREBASE_VAPID_KEY',
      defaultValue: '');

  static const Duration connectTimeout = Duration(seconds: 20);
  static const Duration receiveTimeout = Duration(seconds: 40);

  /// The backend fails with HTTP 500 for files above 2.5 MB.
  static const int maxUploadBytes = 2500000;

  /// Turns a relative `/media/...` path into a full URL. A full URL that
  /// points to the server's own local address (localhost, 127.0.0.1 or
  /// another LAN IP) is moved to [baseUrl], so photos load on the phone.
  static String mediaUrl(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) {
      final uri = Uri.tryParse(path);
      final base = Uri.tryParse(baseUrl);
      if (uri == null || base == null || uri.host == base.host) return path;
      final local = uri.host == 'localhost' ||
          RegExp(r'^\d+\.\d+\.\d+\.\d+$').hasMatch(uri.host);
      if (!local) return path;
      return '$baseUrl${uri.path}${uri.hasQuery ? '?${uri.query}' : ''}';
    }
    return '$baseUrl${path.startsWith('/') ? '' : '/'}$path';
  }
}
