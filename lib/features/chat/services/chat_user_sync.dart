import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'beatrhyz_id_service.dart';

class ChatUserSync {
  static Future<void> syncUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      debugPrint('⚠️ [ChatUserSync] No authenticated user, sync skipped');
      return;
    }

    await BeatrhyzIdService.ensureUserDoc(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName?.trim().isNotEmpty == true
          ? user.displayName!.trim()
          : 'User',
    );

    await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
      'isOnline': true,
      'lastSeen': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    debugPrint('✅ [ChatUserSync] User synced to Firestore: ${user.uid}');
  }
}
