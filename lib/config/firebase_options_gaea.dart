// GAEA HR Firebase project options (hosted under the shared `domex-go` /
// "Tenant Builds" Firebase project).

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class GaeaFirebaseOptions {
  GaeaFirebaseOptions._();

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
    appId: '1:1049172536794:android:a148228d40c58bc22a24e3',
    messagingSenderId: '1049172536794',
    projectId: 'domex-go',
    storageBucket: 'domex-go.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBx3O2aV7osrjAsjFaj2aJ9079VgKXJCz0',
    appId: '1:1049172536794:ios:9eeecde29c2bdbab2a24e3',
    messagingSenderId: '1049172536794',
    projectId: 'domex-go',
    storageBucket: 'domex-go.firebasestorage.app',
    iosBundleId: 'io.digitable.go.gaea.human',
  );
}
