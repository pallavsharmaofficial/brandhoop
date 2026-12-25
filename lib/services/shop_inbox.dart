import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'firebase_boot.dart';

/// What kind of message a customer sent. It decides the notification title and
/// the filter chip in the owner's inbox.
enum EnquiryKind { order, repair, exchange, service, product, other }

class Enquiry {
  const Enquiry({required this.id, required this.kind, required this.text, required this.status, required this.createdAt, this.lang = 'hi'});

  final String id;
  final EnquiryKind kind;
  final String text;
  final String status; // new, seen, done
  final DateTime? createdAt;
  final String lang;

  bool get isNew => status == 'new';

  static Enquiry fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final Map<String, dynamic> m = d.data() ?? <String, dynamic>{};
    return Enquiry(
      id: d.id,
      kind: EnquiryKind.values.firstWhere((EnquiryKind k) => k.name == m['kind'], orElse: () => EnquiryKind.other),
      text: (m['text'] as String?) ?? '',
      status: (m['status'] as String?) ?? 'new',
      createdAt: (m['createdAt'] as Timestamp?)?.toDate(),
      lang: (m['lang'] as String?) ?? 'hi',
    );
  }
}

/// The shop's inbox in the cloud. Every order, repair request or question a
/// customer sends is also written here, so it reaches the owner's phone as a
/// notification even if WhatsApp is never opened. WhatsApp stays the reply
/// channel; this only makes sure nothing is lost.
class ShopInbox {
  ShopInbox._();

  static final ShopInbox instance = ShopInbox._();

  static const int maxText = 1500;

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _col => _db.collection('enquiries');

  /// Records a customer's message. Never throws and never waits long: the
  /// customer's WhatsApp must open whether or not the cloud answers.
  Future<void> submit({required EnquiryKind kind, required String text, required String lang}) async {
    if (!FirebaseBoot.ready) return;
    try {
      final FirebaseAuth auth = FirebaseAuth.instance;
      if (auth.currentUser == null) await auth.signInAnonymously().timeout(const Duration(seconds: 6));
      await _col.add(<String, dynamic>{
        'kind': kind.name,
        'text': text.length > maxText ? text.substring(0, maxText) : text,
        'lang': lang,
        'status': 'new',
        'uid': auth.currentUser!.uid,
        'createdAt': FieldValue.serverTimestamp(),
      }).timeout(const Duration(seconds: 6));
    } catch (e) {
      debugPrint('Enquiry not saved to the cloud (WhatsApp still opens): $e');
    }
  }

  Stream<List<Enquiry>> watch({int limit = 150}) => _col
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots()
      .map((QuerySnapshot<Map<String, dynamic>> s) => s.docs.map(Enquiry.fromDoc).toList());

  Stream<int> watchNewCount() => _col.where('status', isEqualTo: 'new').snapshots().map((QuerySnapshot<Map<String, dynamic>> s) => s.size);

  Future<void> setStatus(String id, String status) => _col.doc(id).update(<String, dynamic>{'status': status});

  Future<void> remove(String id) => _col.doc(id).delete();
}
