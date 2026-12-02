import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'cloudinary_upload_service.dart';

class ImageUploadPage extends StatefulWidget {
  const ImageUploadPage({
    super.key,
    this.imagePicker,
    this.uploadService,
    this.auth,
    this.firestore,
  });

  final ImagePicker? imagePicker;
  final CloudinaryUploadService? uploadService;
  final FirebaseAuth? auth;
  final FirebaseFirestore? firestore;

  @override
  State<ImageUploadPage> createState() => _ImageUploadPageState();
}

class _ImageUploadPageState extends State<ImageUploadPage> {
  late final ImagePicker _picker = widget.imagePicker ?? ImagePicker();
  late final CloudinaryUploadService _uploadService =
      widget.uploadService ?? CloudinaryUploadService();

  Uint8List? _selectedBytes;
  String? _selectedName;
  String? _uploadedUrl;
  String? _errorMessage;
  bool _selecting = false;
  bool _uploading = false;

  bool get _busy => _selecting || _uploading;

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _selectImage() async {
    if (_busy) return;
    setState(() => _selecting = true);

    try {
      final image = await _picker.pickImage(source: ImageSource.gallery);
      if (image == null) return;

      CloudinaryUploadService.validateImage(image.name, await image.length());
      final bytes = await image.readAsBytes();
      CloudinaryUploadService.validateImage(image.name, bytes.length);
      if (!mounted) return;

      setState(() {
        _selectedBytes = bytes;
        _selectedName = image.name;
        _uploadedUrl = null;
        _errorMessage = null;
      });
    } catch (error) {
      if (!mounted) return;
      final message = error is ImageUploadException
          ? error.message
          : 'Unable to select the image. Please try again.';
      setState(() => _errorMessage = message);
      _showMessage(message);
    } finally {
      if (mounted) setState(() => _selecting = false);
    }
  }

  Future<void> _uploadImage() async {
    if (_busy) return;
    final auth = widget.auth ?? FirebaseAuth.instance;
    final user = auth.currentUser;
    if (user == null || user.isAnonymous) {
      _showMessage('Please log in before uploading.');
      return;
    }
    final bytes = _selectedBytes;
    final filename = _selectedName;
    if (bytes == null || filename == null) {
      _showMessage('Select an image first.');
      return;
    }

    setState(() {
      _uploading = true;
      _errorMessage = null;
    });

    try {
      final image = await _uploadService.upload(bytes, filename);
      if (auth.currentUser?.uid != user.uid ||
          auth.currentUser?.isAnonymous != false) {
        throw const ImageUploadException('The account changed during upload.');
      }
      try {
        await (widget.firestore ?? FirebaseFirestore.instance)
            .collection('users')
            .doc(user.uid)
            .collection('uploads')
            .add({
              'imageUrl': image.secureUrl,
              'publicId': image.publicId,
              'createdAt': FieldValue.serverTimestamp(),
            });
      } catch (_) {
        throw const ImageUploadException(
          'The image reached Cloudinary, but its record could not be saved '
          'in Firestore. Check the database before uploading again.',
        );
      }
      if (!mounted) return;
      setState(() => _uploadedUrl = image.secureUrl);
      _showMessage('Image uploaded and linked to your account!');
    } catch (error) {
      if (!mounted) return;
      final message = error is ImageUploadException
          ? error.message
          : 'Upload did not complete. Please try again.';
      setState(() => _errorMessage = message);
      _showMessage(message);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _copyUrl() async {
    try {
      await Clipboard.setData(ClipboardData(text: _uploadedUrl!));
      if (mounted) {
        _showMessage('Image URL copied. Paste it into a Social post.');
      }
    } catch (_) {
      if (mounted) _showMessage('Select and copy the image URL below.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cloudinary Image Upload')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Icon(Icons.cloud_upload, size: 80, color: Colors.indigo),
          const SizedBox(height: 16),
          const Text(
            'Upload Your Image',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Select a JPG, JPEG, or PNG image no larger than 5 MB.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: _busy ? null : _selectImage,
            icon: const Icon(Icons.photo_library),
            label: Text(_selecting ? 'Selecting...' : 'Select Image'),
          ),
          const SizedBox(height: 16),
          if (_selectedBytes != null) ...[
            Text(_selectedName!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            Image.memory(
              _selectedBytes!,
              height: 220,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => const SizedBox(
                height: 120,
                child: Center(child: Text('Unable to preview this image.')),
              ),
            ),
          ] else
            Container(
              height: 180,
              alignment: Alignment.center,
              color: Colors.grey.shade200,
              child: const Text('No image selected'),
            ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _busy || _selectedBytes == null ? null : _uploadImage,
            icon: const Icon(Icons.cloud_upload),
            label: Text(_uploading ? 'Uploading...' : 'Upload Image'),
          ),
          if (_uploading) ...[
            const SizedBox(height: 16),
            const LinearProgressIndicator(),
            const SizedBox(height: 8),
            const Text('Uploading image...', textAlign: TextAlign.center),
          ],
          if (_errorMessage != null) ...[
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          if (_uploadedUrl != null) ...[
            const SizedBox(height: 28),
            const Text(
              'Uploaded Image',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Image.network(
              _uploadedUrl!,
              height: 220,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => const Text(
                'Image uploaded, but the preview could not be loaded. '
                'Try opening the URL in your browser.',
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Cloudinary Image URL',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            SelectableText(_uploadedUrl!),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _copyUrl,
              icon: const Icon(Icons.copy),
              label: const Text('Copy Image URL'),
            ),
            const SizedBox(height: 8),
            const Text(
              'To share this image, return to Dashboard, open Social, tap +, '
              'then enter a caption and paste the URL into Image URL.',
            ),
          ],
        ],
      ),
    );
  }
}
