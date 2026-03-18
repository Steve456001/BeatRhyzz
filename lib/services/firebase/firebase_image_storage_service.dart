import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';

/// Handles Firebase Storage uploads for image files.
///
/// UI pages call this service instead of directly writing Firebase code.
class FirebaseImageStorageService {
  FirebaseImageStorageService({FirebaseStorage? storage})
    : _storage = storage ?? FirebaseStorage.instance;

  final FirebaseStorage _storage;

  /// Uploads an image and returns the download URL.
  Future<String> uploadImage({
    required File file,
    String folder = 'uploads',
  }) async {
    final fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
    final ref = _storage.ref().child('$folder/$fileName');

    debugPrint(
      '☁️ [FirebaseImageStorageService] Upload started: $folder/$fileName',
    );

    await ref.putFile(file);
    final downloadUrl = await ref.getDownloadURL();

    debugPrint('✅ [FirebaseImageStorageService] Upload success: $downloadUrl');
    return downloadUrl;
  }
}
