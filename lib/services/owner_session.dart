// The FID-based register() API is opt-in; the classic token below works with
// the Firebase Admin SDK that the notification function uses.
// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'firebase_boot.dart';
import 'reminders.dart';

/// Who the shop's own people are. These numbers can sign in as the owner. The
/// same list is in backend/firestore.rules, which is what actually protects
/// the data; this copy only decides what the app shows.
class OwnerConfig {
  const OwnerConfig._();

  static const List<String> phones = <String>['8619767291', '7239938540'];

  static bool isOwnerNumber(String? e164) => e164 != null && phones.any((String p) => e164 == '+91$p');
}

enum OwnerStatus { unavailable, signedOut, codeSent, signedIn, notOwner }

/// The owner's sign-in (a one-time code texted by Firebase), the push token of
/// this phone, and nothing else. Customers never touch it.
class OwnerSession extends ChangeNotifier {
  OwnerSession(this._reminders);

  final ReminderService _reminders;

  OwnerStatus _status = OwnerStatus.unavailable;
  OwnerStatus get status => _status;

  String? _verificationId;
  int? _resendToken;
  String? _error;
  String? get error => _error;
  bool busy = false;
  StreamSubscription<RemoteMessage>? _fg;
  StreamSubscription<String>? _refresh;

  bool get available => FirebaseBoot.ready;
  bool get isOwner => _status == OwnerStatus.signedIn;

  /// Looks at the saved sign-in when the app starts.
  Future<void> restore() async {
    if (!FirebaseBoot.ready) return;
    final User? u = FirebaseAuth.instance.currentUser;
    _status = u != null && OwnerConfig.isOwnerNumber(u.phoneNumber) ? OwnerStatus.signedIn : OwnerStatus.signedOut;
    notifyListeners();
    if (isOwner) unawaited(_registerDevice());
  }

  Future<void> sendCode(String phone10) async {
    if (!FirebaseBoot.ready) return;
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(phone10)) {
      _error = 'badPhone';
      notifyListeners();
      return;
    }
    if (!OwnerConfig.phones.contains(phone10)) {
      _error = 'notOwner';
      notifyListeners();
      return;
    }
    busy = true;
    _error = null;
    notifyListeners();
    final Completer<void> sent = Completer<void>();
    await FirebaseAuth.instance.verifyPhoneNumber(
      phoneNumber: '+91$phone10',
      forceResendingToken: _resendToken,
      timeout: const Duration(seconds: 60),
      verificationCompleted: (PhoneAuthCredential c) async {
        // Android can read the SMS itself and sign in without the code being typed.
        try {
          await FirebaseAuth.instance.signInWithCredential(c);
          await _finishSignIn();
        } catch (_) {}
        if (!sent.isCompleted) sent.complete();
      },
      verificationFailed: (FirebaseAuthException e) {
        _error = e.code == 'too-many-requests' ? 'tooMany' : 'smsFailed';
        debugPrint('Phone verification failed: ${e.code} ${e.message}');
        if (!sent.isCompleted) sent.complete();
      },
      codeSent: (String id, int? token) {
        _verificationId = id;
        _resendToken = token;
        _status = OwnerStatus.codeSent;
        if (!sent.isCompleted) sent.complete();
      },
      codeAutoRetrievalTimeout: (String id) => _verificationId = id,
    );
    await sent.future.timeout(const Duration(seconds: 20), onTimeout: () {});
    busy = false;
    notifyListeners();
  }

  Future<void> verify(String code) async {
    final String? id = _verificationId;
    if (id == null) return;
    busy = true;
    _error = null;
    notifyListeners();
    try {
      await FirebaseAuth.instance.signInWithCredential(PhoneAuthProvider.credential(verificationId: id, smsCode: code.trim()));
      await _finishSignIn();
    } on FirebaseAuthException catch (e) {
      _error = e.code == 'invalid-verification-code' ? 'badCode' : 'smsFailed';
    }
    busy = false;
    notifyListeners();
  }

  Future<void> _finishSignIn() async {
    final User? u = FirebaseAuth.instance.currentUser;
    if (u != null && OwnerConfig.isOwnerNumber(u.phoneNumber)) {
      _status = OwnerStatus.signedIn;
      await _registerDevice();
    } else {
      await FirebaseAuth.instance.signOut();
      _status = OwnerStatus.notOwner;
      _error = 'notOwner';
    }
    notifyListeners();
  }

  Future<void> signOut() async {
    await _unregisterDevice();
    await _fg?.cancel();
    await _refresh?.cancel();
    if (FirebaseBoot.ready) await FirebaseAuth.instance.signOut();
    _status = FirebaseBoot.ready ? OwnerStatus.signedOut : OwnerStatus.unavailable;
    _error = null;
    notifyListeners();
  }

  // ---- push --------------------------------------------------------------

  String? _token;

  Future<void> _registerDevice() async {
    try {
      final FirebaseMessaging m = FirebaseMessaging.instance;
      await m.requestPermission();
      _token = await m.getToken();
      if (_token != null) await _saveToken(_token!);
      await _refresh?.cancel();
      _refresh = m.onTokenRefresh.listen((String t) {
        _token = t;
        _saveToken(t);
      });
      await _fg?.cancel();
      // While the app is open Android shows nothing by itself, so show it.
      _fg = FirebaseMessaging.onMessage.listen((RemoteMessage msg) {
        final RemoteNotification? n = msg.notification;
        if (n != null) _reminders.showNow(id: msg.hashCode & 0x7fffffff, title: n.title ?? '', body: n.body ?? '');
      });
    } catch (e) {
      debugPrint('Could not register for push: $e');
    }
  }

  Future<void> _saveToken(String t) => FirebaseFirestore.instance.collection('ownerDevices').doc(t).set(<String, dynamic>{
        'uid': FirebaseAuth.instance.currentUser?.uid,
        'platform': 'android',
        'updatedAt': FieldValue.serverTimestamp(),
      });

  Future<void> _unregisterDevice() async {
    final String? t = _token;
    if (t == null || !FirebaseBoot.ready) return;
    try {
      await FirebaseFirestore.instance.collection('ownerDevices').doc(t).delete();
    } catch (_) {}
  }

  @override
  void dispose() {
    _fg?.cancel();
    _refresh?.cancel();
    super.dispose();
  }
}
