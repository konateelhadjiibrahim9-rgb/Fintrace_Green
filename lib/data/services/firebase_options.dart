import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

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
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for windows - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDummy_Android_API_Key', // À remplacer
    appId: '1:123456789:android:abc123def456ghi', // À remplacer
    messagingSenderId: '123456789', // À remplacer
    projectId: 'fintrace-project', // À remplacer
    storageBucket: 'fintrace-project.appspot.com', // À remplacer
    databaseURL:
        'https://fintrace-project.firebaseio.com', // À remplacer (optionnel)
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDummy_iOS_API_Key', // À remplacer
    appId: '1:123456789:ios:xyz789abc123def', // À remplacer
    messagingSenderId: '123456789', // À remplacer
    projectId: 'fintrace-project', // À remplacer
    storageBucket: 'fintrace-project.appspot.com', // À remplacer
    iosBundleId: 'com.example.finTrace', // À remplacer
    databaseURL:
        'https://fintrace-project.firebaseio.com', // À remplacer (optionnel)
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyDummy_macOS_API_Key', // À remplacer
    appId: '1:123456789:macos:abc123def456ghi', // À remplacer
    messagingSenderId: '123456789', // À remplacer
    projectId: 'fintrace-project', // À remplacer
    storageBucket: 'fintrace-project.appspot.com', // À remplacer
    iosBundleId: 'com.example.finTrace', // À remplacer
    databaseURL:
        'https://fintrace-project.firebaseio.com', // À remplacer (optionnel)
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDummy_Web_API_Key', // À remplacer
    appId: '1:123456789:web:webAppId123456', // À remplacer
    messagingSenderId: '123456789', // À remplacer
    projectId: 'fintrace-project', // À remplacer
    authDomain: 'fintrace-project.firebaseapp.com', // À remplacer
    storageBucket: 'fintrace-project.appspot.com', // À remplacer
    databaseURL:
        'https://fintrace-project.firebaseio.com', // À remplacer (optionnel)
  );
}
