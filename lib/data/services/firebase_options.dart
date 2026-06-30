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
    apiKey: 'AIzaSyATxvfJ_R2Xekw96yE3y_RyPNHAS3rBGPE',
    appId: '1:342190240660:android:c5ef688e015635106bd581',
    messagingSenderId: '342190240660',
    projectId: 'fintrace-green-pro',
    storageBucket: 'fintrace-green-pro.firebasestorage.app',
    databaseURL:
        'https://fintrace-green-pro.firebaseio.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyATxvfJ_R2Xekw96yE3y_RyPNHAS3rBGPE',
    appId: '1:342190240660:ios:c5ef688e015635106bd581',
    messagingSenderId: '342190240660',
    projectId: 'fintrace-green-pro',
    storageBucket: 'fintrace-green-pro.firebasestorage.app',
    iosBundleId: 'ci.fintrace.green',
    databaseURL:
        'https://fintrace-green-pro.firebaseio.com',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyATxvfJ_R2Xekw96yE3y_RyPNHAS3rBGPE',
    appId: '1:342190240660:macos:c5ef688e015635106bd581',
    messagingSenderId: '342190240660',
    projectId: 'fintrace-green-pro',
    storageBucket: 'fintrace-green-pro.firebasestorage.app',
    iosBundleId: 'ci.fintrace.green',
    databaseURL:
        'https://fintrace-green-pro.firebaseio.com',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAeWGj-gdUt7h-n3Inui_iloc0U4Zg2SGc',
    appId: '1:342190240660:web:0528ce34659649066bd581',
    messagingSenderId: '342190240660',
    projectId: 'fintrace-green-pro',
    authDomain: 'fintrace-green-pro.firebaseapp.com',
    storageBucket: 'fintrace-green-pro.firebasestorage.app',
    databaseURL:
        'https://fintrace-green-pro.firebaseio.com',
  );
}
