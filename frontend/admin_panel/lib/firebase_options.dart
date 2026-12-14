// Firebase settings for the Caretaker Admin Panel (web).
// Written by hand instead of `flutterfire configure`.
//
// Fill the PASTE_ values from Firebase Console > Project settings >
// General > Your apps > (web app) > SDK setup and configuration > Config.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show kIsWeb;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    throw UnsupportedError('Firebase is set up for the web admin panel only.');
  }

  static const FirebaseOptions web = FirebaseOptions(
      apiKey: "AIzaSyAslaffsGhf9GbwdeC_sagN8wVBlp2Ub6Y",
      authDomain: "caretaker-465cb.firebaseapp.com",
      projectId: "caretaker-465cb",
      storageBucket: "caretaker-465cb.firebasestorage.app",
      messagingSenderId: "212756799885",
      appId: "1:212756799885:web:55f54ef2cdd230071eddc4",
      measurementId: "G-H16CFSXX11"
  );
}
