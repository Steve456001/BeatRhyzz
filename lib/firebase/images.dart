import 'dart:io';

import 'package:beatrhyz/services/firebase/firebase_image_storage_service.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class FirebaseImagePage extends StatefulWidget {
  const FirebaseImagePage({super.key});

  @override
  State<FirebaseImagePage> createState() => _FirebaseImagePageState();
}

class _FirebaseImagePageState extends State<FirebaseImagePage> {
  // UI-only page; upload logic is separated in service layer.
  final FirebaseImageStorageService _firebaseImageStorageService =
      FirebaseImageStorageService();
  final ImagePicker _picker = ImagePicker();
  File? _imageFile;
  bool _isUploading = false;
  String? _downloadUrl;

  Future<void> _pickImage() async {
    debugPrint('🖼️ [FirebasePage] Opening gallery picker...');
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);

    if (image == null) {
      debugPrint('⚠️ [FirebasePage] User cancelled image picker');
      return;
    }

    setState(() {
      _imageFile = File(image.path);
      _downloadUrl = null;
    });
    debugPrint('📸 [FirebasePage] Image selected: ${image.path}');
  }

  Future<void> _uploadImage() async {
    if (_imageFile == null || _isUploading) {
      debugPrint(
        '⚠️ [FirebasePage] Upload ignored: no image or already uploading',
      );
      return;
    }

    setState(() {
      _isUploading = true;
    });

    try {
      final url = await _firebaseImageStorageService.uploadImage(
        file: _imageFile!,
        folder: 'uploads',
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _downloadUrl = url;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Image uploaded to Firebase Storage')),
      );
      debugPrint('✅ [FirebasePage] Upload success and URL rendered');
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Upload failed: $error')));
      debugPrint('❌ [FirebasePage] Upload failed: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Firebase Image Upload')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white24),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: _imageFile != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(_imageFile!, fit: BoxFit.cover),
                      )
                    : const Text('No image selected'),
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _pickImage,
              child: const Text('Pick Image from Gallery'),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _uploadImage,
              child: Text(
                _isUploading ? 'Uploading...' : 'Upload to Firebase Storage',
              ),
            ),
            if (_downloadUrl != null) ...[
              const SizedBox(height: 10),
              SelectableText(
                _downloadUrl!,
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
