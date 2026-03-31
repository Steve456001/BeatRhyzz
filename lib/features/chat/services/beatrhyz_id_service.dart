import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

class BeatrhyzIdService {
  static const String _chars = 'abcdefghijklmnopqrstuvwxyz0123456789';

  static String normalizeId(String input) {
    var value = input.trim().toLowerCase();
    if (value.isEmpty) {
      return '';
    }
    if (value.startsWith('@') || value.startsWith('#')) {
      value = value.substring(1);
    }
    return '#$value';
  }

  static String generateBeatrhyzId() {
    final random = Random();
    final suffix = List.generate(
      6,
      (_) => _chars[random.nextInt(_chars.length)],
    ).join();
    return '#beats_$suffix';
  }

  static Future<String> getUniqueBeatrhyzId() async {
    String id = generateBeatrhyzId();
    while (true) {
      final query = await FirebaseFirestore.instance
          .collection('users')
          .where('beatrhyzId', isEqualTo: id)
          .limit(1)
          .get();
      if (query.docs.isEmpty) {
        debugPrint('🆔 [BeatRhyzId] Unique id generated: $id');
        return id;
      }
      id = generateBeatrhyzId();
      debugPrint('♻️ [BeatRhyzId] Collision detected, regenerated: $id');
    }
  }

  static Future<void> ensureUserDoc({
    required String uid,
    required String email,
    required String displayName,
  }) async {
    final users = FirebaseFirestore.instance.collection('users');
    final docRef = users.doc(uid);
    final doc = await docRef.get();

    if (doc.exists) {
      final data = doc.data() ?? <String, dynamic>{};
      final token = await FirebaseMessaging.instance.getToken();
      final existingId = (data['beatrhyzId'] ?? '').toString();
      final normalizedExistingId = normalizeId(existingId);

      await docRef.set({
        if ((data['displayName'] ?? '').toString().trim().isEmpty)
          'displayName': displayName,
        if (existingId.trim().isEmpty)
          'beatrhyzId': await getUniqueBeatrhyzId(),
        if (existingId.trim().isNotEmpty && normalizedExistingId != existingId)
          'beatrhyzId': normalizedExistingId,
        'email': email,
        'uid': uid,
        'fcmToken': token ?? '',
        'isOnline': data['isOnline'] == true,
        'lastSeen': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      debugPrint('✅ [Users] Existing user doc synced: $uid');
      return;
    }

    final token = await FirebaseMessaging.instance.getToken();
    final beatrhyzId = await getUniqueBeatrhyzId();

    await docRef.set({
      'displayName': displayName,
      'beatrhyzId': beatrhyzId,
      'email': email,
      'uid': uid,
      'fcmToken': token ?? '',
      'isOnline': true,
      'lastSeen': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    debugPrint('🆕 [Users] New user doc created: $uid ($beatrhyzId)');
  }
}
