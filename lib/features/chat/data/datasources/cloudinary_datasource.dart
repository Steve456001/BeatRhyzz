import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

class CloudinaryDatasource {
  // TODO: Replace with your Cloudinary cloud name.
  static const String cloudName = 'dqhvpo2mq';
  static const String uploadPreset = 'beatrhyzz_chat';

  Future<String?> uploadImage(File imageFile) async {
    try {
      debugPrint('🖼️ [Cloudinary] Uploading image: ${imageFile.path}');
      final uri = Uri.parse(
        'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
      );
      final request = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = uploadPreset
        ..files.add(
          await http.MultipartFile.fromPath(
            'file',
            imageFile.path,
            contentType: MediaType('image', 'jpeg'),
          ),
        );

      final response = await request.send();
      debugPrint('📤 [Cloudinary] Image upload status: ${response.statusCode}');
      if (response.statusCode == 200) {
        final body = jsonDecode(await response.stream.bytesToString());
        debugPrint('✅ [Cloudinary] Image uploaded');
        return body['secure_url'] as String?;
      }
      debugPrint('❌ [Cloudinary] Image upload failed');
      return null;
    } catch (e) {
      debugPrint('💥 [Cloudinary] Image upload error: $e');
      return null;
    }
  }

  Future<String?> uploadAudio(File audioFile) async {
    try {
      debugPrint('🎙️ [Cloudinary] Uploading audio: ${audioFile.path}');
      final uri = Uri.parse(
        'https://api.cloudinary.com/v1_1/$cloudName/video/upload',
      );
      final request = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = uploadPreset
        ..fields['resource_type'] = 'video'
        ..files.add(
          await http.MultipartFile.fromPath(
            'file',
            audioFile.path,
            contentType: MediaType('audio', 'aac'),
          ),
        );

      final response = await request.send();
      debugPrint('📤 [Cloudinary] Audio upload status: ${response.statusCode}');
      if (response.statusCode == 200) {
        final body = jsonDecode(await response.stream.bytesToString());
        debugPrint('✅ [Cloudinary] Audio uploaded');
        return body['secure_url'] as String?;
      }
      debugPrint('❌ [Cloudinary] Audio upload failed');
      return null;
    } catch (e) {
      debugPrint('💥 [Cloudinary] Audio upload error: $e');
      return null;
    }
  }

  Future<String?> uploadVideo(File videoFile) async {
    try {
      debugPrint('🎬 [Cloudinary] Uploading video: ${videoFile.path}');
      final ext = videoFile.path.split('.').last.toLowerCase();
      final mimeType = ext == 'mp4' ? 'video/mp4' : 'video/quicktime';
      final uri = Uri.parse(
        'https://api.cloudinary.com/v1_1/$cloudName/video/upload',
      );
      final request = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = uploadPreset
        ..files.add(
          await http.MultipartFile.fromPath(
            'file',
            videoFile.path,
            contentType: MediaType.parse(mimeType),
          ),
        );

      final response = await request.send();
      debugPrint('📤 [Cloudinary] Video upload status: ${response.statusCode}');
      if (response.statusCode == 200) {
        final body = jsonDecode(await response.stream.bytesToString());
        debugPrint('✅ [Cloudinary] Video uploaded');
        return body['secure_url'] as String?;
      }
      debugPrint('❌ [Cloudinary] Video upload failed');
      return null;
    } catch (e) {
      debugPrint('💥 [Cloudinary] Video upload error: $e');
      return null;
    }
  }

  Future<String?> uploadBeat(File beatFile) async {
    try {
      debugPrint('🥁 [Cloudinary] Uploading beat: ${beatFile.path}');
      final uri = Uri.parse(
        'https://api.cloudinary.com/v1_1/$cloudName/video/upload',
      );
      final request = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = uploadPreset
        ..files.add(
          await http.MultipartFile.fromPath(
            'file',
            beatFile.path,
            contentType: MediaType('audio', 'mpeg'),
          ),
        );

      final response = await request.send();
      debugPrint('📤 [Cloudinary] Beat upload status: ${response.statusCode}');
      if (response.statusCode == 200) {
        final body = jsonDecode(await response.stream.bytesToString());
        debugPrint('✅ [Cloudinary] Beat uploaded');
        return body['secure_url'] as String?;
      }
      debugPrint('❌ [Cloudinary] Beat upload failed');
      return null;
    } catch (e) {
      debugPrint('💥 [Cloudinary] Beat upload error: $e');
      return null;
    }
  }
}
