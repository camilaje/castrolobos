// IMPORTANTE: Reemplaza todos los valores de este archivo con los de tu
// proyecto Firebase. Ejecúta `flutterfire configure` para generarlo automáticamente
// después de crear tu proyecto en console.firebase.google.com
//
// Instrucciones:
// 1. npm install -g firebase-tools
// 2. dart pub global activate flutterfire_cli
// 3. flutterfire configure  (dentro de la carpeta lobos_app/)
//
// Eso generará este archivo automáticamente con tus credenciales reales.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    throw UnsupportedError('Solo se soporta Flutter Web en esta app.');
  }

  // ⚠️ REEMPLAZA estos valores con los de tu proyecto Firebase
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'TU_API_KEY',
    appId: 'TU_APP_ID',
    messagingSenderId: 'TU_SENDER_ID',
    projectId: 'TU_PROJECT_ID',
    authDomain: 'TU_PROJECT_ID.firebaseapp.com',
    storageBucket: 'TU_PROJECT_ID.firebasestorage.app',
  );
}
