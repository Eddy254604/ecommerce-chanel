// ignore_for_file: type=lint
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
        return windows;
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

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCDKTKqnA1RLBD6orvacCE6Kb2pcA51LLI',
    appId: '1:250516615358:android:77bf2df69439eb7af86eef',
    messagingSenderId: '250516615358',
    projectId: 'ecommercemobileapp-28f4d',
    authDomain: 'ecommercemobileapp-28f4d.firebaseapp.com',
    storageBucket: 'ecommercemobileapp-28f4d.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCDKTKqnA1RLBD6orvacCE6Kb2pcA51LLI',
    appId: '1:250516615358:android:77bf2df69439eb7af86eef',
    messagingSenderId: '250516615358',
    projectId: 'ecommercemobileapp-28f4d',
    storageBucket: 'ecommercemobileapp-28f4d.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCDKTKqnA1RLBD6orvacCE6Kb2pcA51LLI',
    appId: '1:250516615358:android:77bf2df69439eb7af86eef',
    messagingSenderId: '250516615358',
    projectId: 'ecommercemobileapp-28f4d',
    storageBucket: 'ecommercemobileapp-28f4d.firebasestorage.app',
    iosBundleId: 'com.eddy.ecommerce_app',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyCDKTKqnA1RLBD6orvacCE6Kb2pcA51LLI',
    appId: '1:250516615358:android:77bf2df69439eb7af86eef',
    messagingSenderId: '250516615358',
    projectId: 'ecommercemobileapp-28f4d',
    storageBucket: 'ecommercemobileapp-28f4d.firebasestorage.app',
    iosBundleId: 'com.eddy.ecommerce_app',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyCDKTKqnA1RLBD6orvacCE6Kb2pcA51LLI',
    appId: '1:250516615358:android:77bf2df69439eb7af86eef',
    messagingSenderId: '250516615358',
    projectId: 'ecommercemobileapp-28f4d',
    authDomain: 'ecommercemobileapp-28f4d.firebaseapp.com',
    storageBucket: 'ecommercemobileapp-28f4d.firebasestorage.app',
  );
}
