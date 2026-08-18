import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show kIsWeb;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    throw UnsupportedError('Solo se soporta Flutter Web en esta app.');
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAmmQTTyPKmEc2ObXnMSWq1L_G4MLTzxg8',
    appId: '1:57447341373:web:8e30cb02ad068c14597954',
    messagingSenderId: '57447341373',
    projectId: 'castrolobos-af031',
    authDomain: 'castrolobos-af031.firebaseapp.com',
    storageBucket: 'castrolobos-af031.firebasestorage.app',
    measurementId: 'G-5LH2YTT2PS',
  );
}
