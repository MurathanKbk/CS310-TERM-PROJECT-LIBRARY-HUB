// Mobile client configuration from the registered LibraryHub apps.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (!kIsWeb) {
      if (defaultTargetPlatform == TargetPlatform.android) return android;
      if (defaultTargetPlatform == TargetPlatform.iOS) return ios;
    }
    throw UnsupportedError('LibraryHub is configured for Android and iOS.');
  }

  static const android = FirebaseOptions(
    apiKey: 'AIzaSyAYGzpXt2UtiCnc43C0BYFhkmy-oaEv41o',
    appId: '1:813518911596:android:69ea6b696cfb7ee8298049',
    messagingSenderId: '813518911596',
    projectId: 'libraryhub-group34',
    storageBucket: 'libraryhub-group34.firebasestorage.app',
  );

  static const ios = FirebaseOptions(
    apiKey: 'AIzaSyCGYaPW-bjBMyeTbBBa1W--rRkRgZPzFLc',
    appId: '1:813518911596:ios:a4bb77df3cfddf11298049',
    messagingSenderId: '813518911596',
    projectId: 'libraryhub-group34',
    storageBucket: 'libraryhub-group34.firebasestorage.app',
    iosBundleId: 'com.libraryhub.libraryHub',
  );
}
