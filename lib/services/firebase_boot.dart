import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Starts Firebase if the app was built with a Firebase project
/// (android/app/google-services.json). Without one the app runs exactly as
/// before: enquiries go to WhatsApp only and the owner tools work offline.
class FirebaseBoot {
  const FirebaseBoot._();

  static bool ready = false;

  /// Firebase is used in the Android app only. The website stays a plain
  /// storefront, so it never opens a connection to the shop's database.
  static Future<bool> init() async {
    if (ready) return true;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      await Firebase.initializeApp().timeout(const Duration(seconds: 8));
      ready = true;
    } catch (e) {
      debugPrint('Firebase is not set up in this build: $e');
      ready = false;
    }
    return ready;
  }
}
