import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are only configured for Android.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyD0j-QpVdqJrqIkmoXW3cvwC_gQtwFeDSE',
    appId: '1:548220484656:android:048d2e01158b538ace81f5',
    messagingSenderId: '548220484656',
    projectId: 'readly-5c893',
    storageBucket: 'readly-5c893.firebasestorage.app',
  );
}
