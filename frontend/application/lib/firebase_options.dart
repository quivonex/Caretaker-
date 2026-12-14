// Firebase settings for the Caretaker mobile app (Android).
// Written by hand instead of `flutterfire configure`.
//
// Fill the two PASTE_ values from android/app/google-services.json:
//   apiKey -> client[0].api_key[0].current_key   (starts with "AIza")
//   appId  -> client[0].client_info.mobilesdk_app_id (1:212756799885:android:...)
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError('Firebase is set up for Android only.');
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
            'Firebase is set up for Android only ($defaultTargetPlatform).');
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyC52rBEl-1W4IvjrxeNsyvOQOx2gKZRyaY',
    appId: '1:212756799885:android:ce0511203355595d1eddc4',
    messagingSenderId: '212756799885',
    projectId: 'caretaker-465cb',
    storageBucket: 'caretaker-465cb.firebasestorage.app',
  );
}
