// Firebase configuration for admin dashboard (web only)
// Uses the same Firebase project as the mobile app

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    // Admin dashboard is web-only
    return web;
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAcxhsFJMH0VLDQRMvQaaHrgiYIW84gNlo',
    appId: '1:792700783094:web:328818116396deaf8ddfd7',
    messagingSenderId: '792700783094',
    projectId: 'coffeeapp-11809',
    authDomain: 'coffeeapp-11809.firebaseapp.com',
    storageBucket: 'coffeeapp-11809.firebasestorage.app',
    measurementId: 'G-NCZSGFWJJG',
  );
}
