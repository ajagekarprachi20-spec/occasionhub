import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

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
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  // 🔹 ANDROID CONFIG
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBx_I4LmYc2t2bSSJQmuFzBbrRFqrZbwEU',
    appId: '1:959900810236:android:7a71faa739bb30c2d85079',
    messagingSenderId: '959900810236',
    projectId: 'occasionhub',
    storageBucket: 'occasionhub.appspot.com',
  );

  // 🔹 iOS CONFIG
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBQUJCUl6KHABr6bjMSEv2C6VJf4hKpe_8',
    appId: '1:959900810236:ios:dcdddb7d0ce65f5bd85079',
    messagingSenderId: '959900810236',
    projectId: 'occasionhub',
    storageBucket: 'occasionhub.appspot.com',
    iosBundleId: 'com.example.occasionhub',
  );

  // 🔹 WEB CONFIG (optional)
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'WEB_API_KEY',
    appId: 'WEB_APP_ID',
    messagingSenderId: 'MESSAGING_SENDER_ID',
    projectId: 'occasionhub',
    authDomain: 'occasionhub.firebaseapp.com',
    storageBucket: 'occasionhub.appspot.com',
  );
}
