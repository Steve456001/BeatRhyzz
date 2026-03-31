import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class OnlineService {
  static String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  static Future<void> setOnline() async {
    final uid = _uid;
    if (uid == null) {
      debugPrint('⚠️ [OnlineService] setOnline skipped, uid is null');
      return;
    }

    await FirebaseFirestore.instance.collection('users').doc(uid).set({
      'isOnline': true,
      'lastSeen': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    debugPrint('🟢 [OnlineService] User marked online: $uid');
  }

  static Future<void> setOffline() async {
    final uid = _uid;
    if (uid == null) {
      debugPrint('⚠️ [OnlineService] setOffline skipped, uid is null');
      return;
    }

    await FirebaseFirestore.instance.collection('users').doc(uid).set({
      'isOnline': false,
      'lastSeen': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    debugPrint('🔴 [OnlineService] User marked offline: $uid');
  }

  static String formatLastSeen(DateTime lastSeen) {
    final now = DateTime.now();
    final diff = now.difference(lastSeen);

    if (diff.inSeconds < 60) {
      return 'Just now';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes} minutes ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours} hours ago';
    } else if (diff.inDays == 1) {
      return 'Yesterday';
    }

    return '${lastSeen.day}/${lastSeen.month}/${lastSeen.year}';
  }
}
