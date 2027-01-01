import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Default [FirebaseOptions] for the Pocket HR / Common HR app.
class DefaultFirebaseOptions {
  DefaultFirebaseOptions._();

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) throw UnsupportedError('Web is not supported.');
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
            'Platform ${defaultTargetPlatform.name} is not supported.');
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBdiBH_uJYTaDBEV5zP4JTOZF0oef1wrgM',
    appId: '1:1049172536794:android:72dee4849152477c2a24e3',
    messagingSenderId: '1049172536794',
    projectId: 'domex-go',
    storageBucket: 'domex-go.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyChHGzYofdgILci5bPdCpFMBclhbESBwT0',
    appId: '1:912364213375:ios:54c08693da5a2a7b8f5b4a',
    messagingSenderId: '912364213375',
    projectId: 'dsspa-73a47',
    storageBucket: 'dsspa-73a47.appspot.com',
    iosBundleId: 'com.example.statelink',
  );
}

typedef DigitableFirebaseOptions = DefaultFirebaseOptions;
