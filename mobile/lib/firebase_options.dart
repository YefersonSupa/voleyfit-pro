// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Configuración de Firebase para VoleyFit Pro.
/// Utiliza la instancia de Cloud Firestore aislada bajo 'voleyfit_usuarios'.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions no soportado en esta plataforma.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBnsbeBK5ae2OEQZQ8EfOafj5ZPUf1KcNA',
    appId: '1:606273916961:web:aa5cf62344f62230c9d360',
    messagingSenderId: '606273916961',
    projectId: 'cloudjournal-unsaac',
    authDomain: 'cloudjournal-unsaac.firebaseapp.com',
    storageBucket: 'cloudjournal-unsaac.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBnsbeBK5ae2OEQZQ8EfOafj5ZPUf1KcNA',
    appId: '1:606273916961:web:aa5cf62344f62230c9d360',
    messagingSenderId: '606273916961',
    projectId: 'cloudjournal-unsaac',
    storageBucket: 'cloudjournal-unsaac.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBnsbeBK5ae2OEQZQ8EfOafj5ZPUf1KcNA',
    appId: '1:606273916961:web:aa5cf62344f62230c9d360',
    messagingSenderId: '606273916961',
    projectId: 'cloudjournal-unsaac',
    storageBucket: 'cloudjournal-unsaac.firebasestorage.app',
    iosBundleId: 'pe.edu.unsaac.voleyfitMobile',
  );

  static const FirebaseOptions macos = ios;
  static const FirebaseOptions windows = web;
}
