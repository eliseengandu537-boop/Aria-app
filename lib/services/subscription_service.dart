import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class SubscriptionService extends ChangeNotifier {
  static const int freeReminderLimit = 10;

  bool _isPremium = false;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _sub;

  bool get isPremium => _isPremium;
  int get freeLimit => freeReminderLimit;

  SubscriptionService() {
    FirebaseAuth.instance.authStateChanges().listen(_onAuthChanged);
  }

  void _onAuthChanged(User? user) {
    _sub?.cancel();
    if (user == null) {
      _isPremium = false;
      notifyListeners();
      return;
    }
    _sub = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .snapshots()
        .listen((doc) {
      _isPremium = (doc.data()?['isPremium'] as bool?) ?? false;
      notifyListeners();
    });
  }

  Future<void> markPremium(bool value) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .set({'isPremium': value, 'updatedAt': FieldValue.serverTimestamp()},
            SetOptions(merge: true));
  }

  bool canAddMore(int currentCount) {
    if (_isPremium) return true;
    return currentCount < freeReminderLimit;
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
