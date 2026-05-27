// This is a PLACEHOLDER file.
//
// You will replace this file by running the FlutterFire CLI:
//
//   dart pub global activate flutterfire_cli
//   flutterfire configure
//
// That command will create your real firebase_options.dart with the API keys
// and project IDs for your own Firebase project. Do not edit by hand.

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'This placeholder only supports Android. Run `flutterfire configure` '
          'to generate the real firebase_options.dart for all platforms.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCOexZ_4REqMwB8goNrru5cpHJ3-iPFHQw',
    appId: '1:555437238203:android:28e0d1e9a22d2e9f05069e',
    messagingSenderId: '555437238203',
    projectId: 'remindly-911',
    storageBucket: 'remindly-911.firebasestorage.app',
  );

  // These are placeholder values. Replace by running `flutterfire configure`.
}