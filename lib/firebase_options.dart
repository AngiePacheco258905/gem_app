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
    apiKey: 'AIzaSyBKEQOKyvhjSnp6o0jIz_VRD7M1aejf0x0',
    appId: '1:1083501647739:web:0f303f2b20cd8064640fde',
    messagingSenderId: '1083501647739',
    projectId: 'gem-project-56903',
    authDomain: 'gem-project-56903.firebaseapp.com',
    storageBucket: 'gem-project-56903.firebasestorage.app',
    measurementId: 'G-ZPFMFYJNPT',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyB3LtJreRJ0L9Mkf7ZTvnXMYweh417oYbU',
    appId: '1:1083501647739:android:95f08dc2dc16595b640fde',
    messagingSenderId: '1083501647739',
    projectId: 'gem-project-56903',
    storageBucket: 'gem-project-56903.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCHPZA4i5TkMnWq6W1qLs4SmJKTV991JTs',
    appId: '1:1083501647739:ios:e5a04d26d6a82355640fde',
    messagingSenderId: '1083501647739',
    projectId: 'gem-project-56903',
    storageBucket: 'gem-project-56903.firebasestorage.app',
    iosBundleId: 'com.example.gemAppNew',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyCHPZA4i5TkMnWq6W1qLs4SmJKTV991JTs',
    appId: '1:1083501647739:ios:e5a04d26d6a82355640fde',
    messagingSenderId: '1083501647739',
    projectId: 'gem-project-56903',
    storageBucket: 'gem-project-56903.firebasestorage.app',
    iosBundleId: 'com.example.gemAppNew',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyBKEQOKyvhjSnp6o0jIz_VRD7M1aejf0x0',
    appId: '1:1083501647739:web:159f6ef54f0c6f3d640fde',
    messagingSenderId: '1083501647739',
    projectId: 'gem-project-56903',
    authDomain: 'gem-project-56903.firebaseapp.com',
    storageBucket: 'gem-project-56903.firebasestorage.app',
    measurementId: 'G-664XXK35MV',
  );

}
