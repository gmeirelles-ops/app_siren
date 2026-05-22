// File generated / ajustado para Sistema Sirenes QA.
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

import 'config/firebase_config.dart';

/// Default [FirebaseOptions] for use with your Firebase apps.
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
      case TargetPlatform.linux:
        return linux;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCjM3BDIWNqEtaK88ui4Zl6kcuCHhDZxdY',
    appId: '1:821053139929:web:1f18cd34d7fce87de807c8',
    messagingSenderId: '821053139929',
    projectId: FirebaseConfig.projectId,
    authDomain: 'sistema-sirenes-qa.firebaseapp.com',
    storageBucket: 'sistema-sirenes-qa.firebasestorage.app',
    databaseURL: FirebaseConfig.databaseUrl,
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCjM3BDIWNqEtaK88ui4Zl6kcuCHhDZxdY',
    appId: '1:821053139929:web:1f18cd34d7fce87de807c8',
    messagingSenderId: '821053139929',
    projectId: FirebaseConfig.projectId,
    storageBucket: 'sistema-sirenes-qa.firebasestorage.app',
    databaseURL: FirebaseConfig.databaseUrl,
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCjM3BDIWNqEtaK88ui4Zl6kcuCHhDZxdY',
    appId: '1:821053139929:web:1f18cd34d7fce87de807c8',
    messagingSenderId: '821053139929',
    projectId: FirebaseConfig.projectId,
    storageBucket: 'sistema-sirenes-qa.firebasestorage.app',
    databaseURL: FirebaseConfig.databaseUrl,
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyCjM3BDIWNqEtaK88ui4Zl6kcuCHhDZxdY',
    appId: '1:821053139929:web:1f18cd34d7fce87de807c8',
    messagingSenderId: '821053139929',
    projectId: FirebaseConfig.projectId,
    storageBucket: 'sistema-sirenes-qa.firebasestorage.app',
    databaseURL: FirebaseConfig.databaseUrl,
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyCjM3BDIWNqEtaK88ui4Zl6kcuCHhDZxdY',
    appId: '1:821053139929:web:56a2ec46cbb838dae807c8',
    messagingSenderId: '821053139929',
    projectId: FirebaseConfig.projectId,
    authDomain: 'sistema-sirenes-qa.firebaseapp.com',
    storageBucket: 'sistema-sirenes-qa.firebasestorage.app',
    databaseURL: FirebaseConfig.databaseUrl,
    measurementId: 'G-T7EZQLQX0C',
  );

  static const FirebaseOptions linux = FirebaseOptions(
    apiKey: 'AIzaSyCjM3BDIWNqEtaK88ui4Zl6kcuCHhDZxdY',
    appId: '1:821053139929:web:1f18cd34d7fce87de807c8',
    messagingSenderId: '821053139929',
    projectId: FirebaseConfig.projectId,
    storageBucket: 'sistema-sirenes-qa.firebasestorage.app',
    databaseURL: FirebaseConfig.databaseUrl,
  );
}
