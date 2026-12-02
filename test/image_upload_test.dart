import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'support/test_firebase.dart';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:roque_navigation_app/cloudinary_upload_service.dart';
import 'package:roque_navigation_app/dashboard_page.dart';
import 'package:roque_navigation_app/image_upload_page.dart';

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aK9sAAAAASUVORK5CYII=',
);
const _uploadedUrl =
    'https://res.cloudinary.com/student/image/upload/photo.png';

class _UploadClient extends http.BaseClient {
  _UploadClient({
    this.status = 200,
    this.body = '{"secure_url":"$_uploadedUrl","public_id":"photo"}',
  });

  final int status;
  final String body;
  Completer<void>? gate;
  http.BaseRequest? request;
  Uint8List? requestBody;
  Exception? error;
  int sends = 0;
  bool closed = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    sends++;
    this.request = request;
    requestBody = await request.finalize().toBytes();
    if (gate != null) await gate!.future;
    if (error != null) throw error!;
    return http.StreamedResponse(Stream.value(utf8.encode(body)), status);
  }

  @override
  void close() => closed = true;
}

class _ImagePicker extends ImagePicker {
  XFile? nextImage = XFile.fromData(_png, path: 'photo.png');

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async => nextImage;
}

CloudinaryUploadService _service(_UploadClient client) =>
    CloudinaryUploadService(
      cloudName: 'student',
      uploadPreset: 'student_image_upload',
      clientFactory: () => client,
    );

Future<void> _openPage(
  WidgetTester tester,
  _ImagePicker picker,
  _UploadClient client, {
  TestAuth? auth,
  TestFirestore? firestore,
}) async {
  tester.view.physicalSize = const Size(900, 1300);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      home: ImageUploadPage(
        imagePicker: picker,
        uploadService: _service(client),
        auth:
            auth ??
            (TestAuth()
              ..currentUser = TestUser('account-a', 'account-a@example.com')),
        firestore: firestore ?? TestFirestore(),
      ),
    ),
  );
}

Future<void> _select(WidgetTester tester) async {
  await tester.tap(find.text('Select Image'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'upload saves URL public ID and timestamp under its original UID',
    (tester) async {
      final db = TestFirestore();
      await _openPage(tester, _ImagePicker(), _UploadClient(), firestore: db);
      await _select(tester);
      await tester.tap(find.text('Upload Image'));
      await tester.pumpAndSettle();
      final record = db
          .records('users/account-a/uploads')
          .records
          .values
          .single;
      expect(
        record.keys,
        unorderedEquals(['imageUrl', 'publicId', 'createdAt']),
      );
      expect(record['imageUrl'], _uploadedUrl);
      expect(record['publicId'], 'photo');
      expect(record['createdAt'], isA<FieldValue>());
      expect(
        find.text('Image uploaded and linked to your account!'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'anonymous and signed-out users cannot start a Cloudinary upload',
    (tester) async {
      final client = _UploadClient();
      final auth = TestAuth();
      await _openPage(tester, _ImagePicker(), client, auth: auth);
      await _select(tester);
      for (final user in [
        null,
        TestUser('anonymous', null, isAnonymous: true),
      ]) {
        auth.currentUser = user;
        await tester.tap(find.text('Upload Image'));
        await tester.pumpAndSettle();
        expect(find.text('Please log in before uploading.'), findsOneWidget);
      }
      expect(client.sends, 0);
    },
  );

  testWidgets(
    'changing accounts during upload cannot save metadata to either account',
    (tester) async {
      final client = _UploadClient()..gate = Completer<void>();
      final auth = TestAuth()
        ..currentUser = TestUser('account-a', 'a@example.com');
      final db = TestFirestore();
      await _openPage(
        tester,
        _ImagePicker(),
        client,
        auth: auth,
        firestore: db,
      );
      await _select(tester);
      await tester.tap(find.text('Upload Image'));
      await tester.pump();
      auth.changeUser(TestUser('account-b', 'b@example.com'));
      client.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('The account changed during upload.'), findsWidgets);
      expect(db.collections, isEmpty);
      expect(
        find.text('Image uploaded and linked to your account!'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'metadata failure warns that Cloudinary already received the image',
    (tester) async {
      final db = TestFirestore();
      db.records('users/account-a/uploads').writeError = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );
      await _openPage(tester, _ImagePicker(), _UploadClient(), firestore: db);
      await _select(tester);
      await tester.tap(find.text('Upload Image'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Check the database before uploading again.'),
        findsWidgets,
      );
      expect(
        find.text('Image uploaded and linked to your account!'),
        findsNothing,
      );
      expect(find.byType(SelectableText), findsNothing);
    },
  );

  group('Cloudinary upload request', () {
    test('sends multipart bytes and preset and reads the HTTPS URL', () async {
      final client = _UploadClient(status: 201);
      final image = await _service(client).upload(_png, 'photo.png');
      expect(image.secureUrl, _uploadedUrl);
      expect(image.publicId, 'photo');
      expect(client.request!.method, 'POST');
      expect(
        client.request!.url.toString(),
        'https://api.cloudinary.com/v1_1/student/image/upload',
      );
      final request = client.request! as http.MultipartRequest;
      expect(request.fields, {'upload_preset': 'student_image_upload'});
      expect(request.files.single.field, 'file');
      expect(request.files.single.filename, 'photo.png');
      expect(request.files.single.length, _png.length);
      expect(client.requestBody!.length, greaterThan(_png.length));
      expect(client.closed, isTrue);
    });

    test(
      'rejects unsupported, empty, and oversized files before HTTP',
      () async {
        final client = _UploadClient();
        for (final input in [
          ('photo.gif', _png),
          ('empty.png', Uint8List(0)),
          ('large.jpg', Uint8List(CloudinaryUploadService.maxBytes + 1)),
        ]) {
          await expectLater(
            _service(client).upload(input.$2, input.$1),
            throwsA(isA<ImageUploadException>()),
          );
        }
        expect(client.sends, 0);
        expect(
          () => CloudinaryUploadService.validateImage(
            'PHOTO.JPG',
            CloudinaryUploadService.maxBytes,
          ),
          returnsNormally,
        );
      },
    );

    test('missing Cloud Name prevents a request', () async {
      final client = _UploadClient();
      final service = CloudinaryUploadService(
        cloudName: 'YOUR_CLOUD_NAME',
        clientFactory: () => client,
      );
      await expectLater(
        service.upload(_png, 'photo.png'),
        throwsA(isA<ImageUploadException>()),
      );
      expect(client.sends, 0);
    });

    test('shows the Cloudinary rejection and releases the client', () async {
      final client = _UploadClient(
        status: 400,
        body: '{"error":{"message":"Upload preset not found"}}',
      );
      await expectLater(
        _service(client).upload(_png, 'photo.png'),
        throwsA(
          isA<ImageUploadException>().having(
            (error) => error.message,
            'message',
            contains('Upload preset not found'),
          ),
        ),
      );
      expect(client.closed, isTrue);
    });

    test(
      'rejects invalid JSON and missing or insecure returned URLs',
      () async {
        for (final body in [
          'not JSON',
          '{}',
          '{"secure_url":"http://test/a"}',
        ]) {
          final client = _UploadClient(body: body);
          await expectLater(
            _service(client).upload(_png, 'photo.png'),
            throwsA(isA<ImageUploadException>()),
          );
          expect(client.closed, isTrue);
        }
      },
    );

    test(
      'timeout releases the client and warns before another upload',
      () async {
        final client = _UploadClient()..gate = Completer<void>();
        final service = CloudinaryUploadService(
          cloudName: 'student',
          clientFactory: () => client,
          timeout: const Duration(milliseconds: 5),
        );
        await expectLater(
          service.upload(_png, 'photo.png'),
          throwsA(
            isA<ImageUploadException>().having(
              (error) => error.message,
              'message',
              contains('Check Cloudinary before retrying'),
            ),
          ),
        );
        expect(client.closed, isTrue);
        client.gate!.complete();
      },
    );

    test('network failures have a useful message', () async {
      final client = _UploadClient()..error = http.ClientException('offline');
      await expectLater(
        _service(client).upload(_png, 'photo.png'),
        throwsA(
          isA<ImageUploadException>().having(
            (error) => error.message,
            'message',
            contains('internet connection'),
          ),
        ),
      );
      expect(client.closed, isTrue);
    });
  });

  testWidgets('Dashboard opens Image Upload with uploading disabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: DashboardPage(username: 'admin')),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Upload Image'), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Upload Image'));
    await tester.pumpAndSettle();
    expect(find.byType(ImageUploadPage), findsOneWidget);
    expect(find.text('No image selected'), findsOneWidget);
    expect(
      tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
      isNull,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Welcome, admin!'), findsOneWidget);
  });

  testWidgets('selection previews bytes and cancellation retains the image', (
    tester,
  ) async {
    final picker = _ImagePicker();
    await _openPage(tester, picker, _UploadClient());
    await _select(tester);
    expect(find.text('photo.png'), findsOneWidget);
    expect(tester.widget<Image>(find.byType(Image)).image, isA<MemoryImage>());
    picker.nextImage = null;
    await _select(tester);
    expect(find.text('photo.png'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('invalid selection preserves the previous valid image', (
    tester,
  ) async {
    final picker = _ImagePicker();
    await _openPage(tester, picker, _UploadClient());
    await _select(tester);
    picker.nextImage = XFile.fromData(_png, path: 'invalid.gif');
    await _select(tester);
    expect(find.text('photo.png'), findsOneWidget);
    expect(find.text('Select a JPG, JPEG, or PNG image.'), findsWidgets);
    picker.nextImage = XFile.fromData(
      Uint8List(CloudinaryUploadService.maxBytes + 1),
      path: 'large.png',
    );
    await _select(tester);
    expect(find.text('Select an image no larger than 5 MB.'), findsWidgets);
    expect(find.text('photo.png'), findsOneWidget);
  });

  testWidgets('upload locks controls then displays the returned URL', (
    tester,
  ) async {
    final client = _UploadClient()..gate = Completer<void>();
    final picker = _ImagePicker();
    await _openPage(tester, picker, client);
    await _select(tester);
    await tester.tap(find.text('Upload Image'));
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(
      tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
      isNull,
    );
    expect(
      tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
      isNull,
    );
    client.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text(_uploadedUrl), findsOneWidget);
    expect(find.text('Copy Image URL'), findsOneWidget);
    expect(
      find.text('Image uploaded and linked to your account!'),
      findsOneWidget,
    );
    expect(find.byType(LinearProgressIndicator), findsNothing);
    picker.nextImage = null;
    await _select(tester);
    expect(find.text(_uploadedUrl), findsOneWidget);
    picker.nextImage = XFile.fromData(_png, path: 'new.png');
    await _select(tester);
    expect(find.text(_uploadedUrl), findsNothing);
    expect(find.text('new.png'), findsOneWidget);
  });

  testWidgets('failed upload allows retry and keeps the selected image', (
    tester,
  ) async {
    await _openPage(
      tester,
      _ImagePicker(),
      _UploadClient(status: 500, body: '<html>Unavailable</html>'),
    );
    await _select(tester);
    await tester.tap(find.text('Upload Image'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Upload rejected (500)'), findsWidgets);
    expect(find.text('photo.png'), findsOneWidget);
    expect(find.byType(SelectableText), findsNothing);
    expect(
      tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
      isNotNull,
    );
  });

  testWidgets(
    'leaving the page during an upload does not update disposed state',
    (tester) async {
      final client = _UploadClient()..gate = Completer<void>();
      await _openPage(tester, _ImagePicker(), client);
      await _select(tester);
      await tester.tap(find.text('Upload Image'));
      await tester.pump();
      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      client.gate!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(client.closed, isTrue);
    },
  );
}
