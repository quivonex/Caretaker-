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

  /// The backend allows files up to 10 MB (PDF, JPG, PNG, WEBP).
  static const int maxUploadBytes = 10 * 1024 * 1024;

  /// Turns a relative `/media/...` path into a full URL.
  static String mediaUrl(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    return '$baseUrl${path.startsWith('/') ? '' : '/'}$path';
  }
}
