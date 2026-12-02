import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'cloudinary_config.dart';

class ImageUploadException implements Exception {
  const ImageUploadException(this.message);

  final String message;

  @override
  String toString() => message;
}

class CloudinaryImage {
  const CloudinaryImage({required this.secureUrl, required this.publicId});

  final String secureUrl;
  final String publicId;
}

class CloudinaryUploadService {
  CloudinaryUploadService({
    this.cloudName = CloudinaryConfig.cloudName,
    this.uploadPreset = CloudinaryConfig.uploadPreset,
    http.Client Function()? clientFactory,
    this.timeout = const Duration(seconds: 60),
  }) : _clientFactory = clientFactory ?? http.Client.new;

  static const maxBytes = 5 * 1024 * 1024;

  final String cloudName;
  final String uploadPreset;
  final Duration timeout;
  final http.Client Function() _clientFactory;

  static void validateImage(String filename, int length) {
    final extension = filename.split('.').last.toLowerCase();
    if (!['jpg', 'jpeg', 'png'].contains(extension)) {
      throw const ImageUploadException('Select a JPG, JPEG, or PNG image.');
    }
    if (length == 0) {
      throw const ImageUploadException('The selected image is empty.');
    }
    if (length > maxBytes) {
      throw const ImageUploadException('Select an image no larger than 5 MB.');
    }
  }

  Future<CloudinaryImage> upload(Uint8List bytes, String filename) async {
    validateImage(filename, bytes.length);
    if (cloudName.isEmpty || cloudName == 'YOUR_CLOUD_NAME') {
      throw const ImageUploadException(
        'Enter your Cloudinary Cloud Name in cloudinary_config.dart first.',
      );
    }
    if (!RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(cloudName) ||
        uploadPreset.trim().isEmpty) {
      throw const ImageUploadException(
        'Check your Cloudinary Cloud Name and unsigned upload preset.',
      );
    }

    final client = _clientFactory();
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.https('api.cloudinary.com', '/v1_1/$cloudName/image/upload'),
      );
      request.fields['upload_preset'] = uploadPreset;
      request.files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: filename),
      );

      final response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(timeout);

      Object? decoded;
      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        // A proxy or an unavailable service can return a non-JSON response.
      }

      if (response.statusCode != 200 && response.statusCode != 201) {
        final error = decoded is Map ? decoded['error'] : null;
        final message = error is Map ? error['message'] : null;
        throw ImageUploadException(
          message is String && message.isNotEmpty
              ? 'Upload rejected: $message'
              : 'Upload rejected (${response.statusCode}). Check your Cloud '
                    'Name, unsigned preset, and file restrictions.',
        );
      }

      final secureUrl = decoded is Map ? decoded['secure_url'] : null;
      final uri = secureUrl is String ? Uri.tryParse(secureUrl) : null;
      if (uri == null ||
          uri.scheme != 'https' ||
          uri.host != 'res.cloudinary.com') {
        throw const ImageUploadException(
          'Cloudinary did not return a valid HTTPS image URL.',
        );
      }
      final publicId = decoded is Map ? decoded['public_id'] : null;
      if (publicId is! String || publicId.trim().isEmpty) {
        throw const ImageUploadException(
          'Cloudinary did not return an image public ID. '
          'Check Cloudinary before uploading again.',
        );
      }
      return CloudinaryImage(
        secureUrl: secureUrl as String,
        publicId: publicId,
      );
    } on TimeoutException {
      throw const ImageUploadException(
        'The upload timed out. Check Cloudinary before retrying; '
        'the image may already have uploaded.',
      );
    } on http.ClientException {
      throw const ImageUploadException(
        'Unable to reach Cloudinary. Check your internet connection and retry.',
      );
    } finally {
      client.close();
    }
  }
}
