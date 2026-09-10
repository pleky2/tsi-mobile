// Firebase options for the kawanshop-tsi project, matching:
//   - android/app/google-services.json
//   - ios/Runner/GoogleService-Info.plist

import 'dart:io';
import 'package:firebase_core/firebase_core.dart';

class FirebaseProjectConfig {
  static const senderId = '907419405708';
  static const projectId = 'kawanshop-tsi';
  static const storageBucket = 'kawanshop-tsi.firebasestorage.app';
  static const androidApiKey = 'AIzaSyAnvOdFujNpVp-65Yu8nf3MpCb2B5AoJcs';
  static const androidAppId = '1:907419405708:android:2935705400e49302a4daa9';
  static const iosApiKey = 'AIzaSyBxiynEJQeWbr3K5dfbwSEg4fnyRSdchBQ';
  static const iosAppId = '1:907419405708:ios:9fe96a05c60d11c2a4daa9';
  static const iosBundleId = 'com.kawanshop.tsi';
}

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (Platform.isAndroid) {
      return android;
    }
    if (Platform.isIOS) {
      return ios;
    }
    throw UnsupportedError(
      'DefaultFirebaseOptions are not supported for this platform.',
    );
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: FirebaseProjectConfig.androidApiKey,
    appId: FirebaseProjectConfig.androidAppId,
    messagingSenderId: FirebaseProjectConfig.senderId,
    projectId: FirebaseProjectConfig.projectId,
    storageBucket: FirebaseProjectConfig.storageBucket,
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: FirebaseProjectConfig.iosApiKey,
    appId: FirebaseProjectConfig.iosAppId,
    messagingSenderId: FirebaseProjectConfig.senderId,
    projectId: FirebaseProjectConfig.projectId,
    storageBucket: FirebaseProjectConfig.storageBucket,
    iosBundleId: FirebaseProjectConfig.iosBundleId,
  );
}
