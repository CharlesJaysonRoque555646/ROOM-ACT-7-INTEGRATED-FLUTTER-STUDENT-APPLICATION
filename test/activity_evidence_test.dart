import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:roque_navigation_app/cloudinary_upload_service.dart';
import 'package:roque_navigation_app/image_upload_page.dart';
import 'package:roque_navigation_app/login_screen.dart';
import 'package:roque_navigation_app/main_screen.dart';
import 'package:roque_navigation_app/student_crud_page.dart';

import 'integration_flow_test.dart' show selectTab;
import 'social_feed_test.dart' as support;
import 'support/test_firebase.dart';

// These captures render the actual Flutter widgets with isolated service doubles.
// They demonstrate UI behavior, not live Firebase/Cloudinary service operations.
final evidenceKey = GlobalKey();
const evidenceFolder = 'docs/screenshots/firebase_auth_automated';

Future<void> capture(WidgetTester tester, String name, {GlobalKey? key}) async {
  if (!const bool.fromEnvironment('SAVE_SCREENSHOTS')) return;
  await tester.pumpAndSettle();
  final boundary =
      (key ?? evidenceKey).currentContext!.findRenderObject()!
          as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final output = File('$evidenceFolder/$name.png');
    output.parent.createSync(recursive: true);
    output.writeAsBytesSync(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

Future<void> renderPage(WidgetTester tester, Widget page) async {
  await tester.pumpWidget(
    RepaintBoundary(
      key: evidenceKey,
      child: MaterialApp(
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
          useMaterial3: true,
        ),
        home: page,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class EvidencePicker extends ImagePicker {
  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async => XFile.fromData(
    File('test/fixtures/activity_upload.png').readAsBytesSync(),
    path: 'activity_upload.png',
  );
}

class EvidenceUploadService extends CloudinaryUploadService {
  @override
  Future<CloudinaryImage> upload(Uint8List bytes, String filename) async {
    CloudinaryUploadService.validateImage(filename, bytes.length);
    return const CloudinaryImage(
      secureUrl: 'https://res.cloudinary.com/demo/image/upload/sample.jpg',
      publicId: 'automated-evidence/sample',
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    if (const bool.fromEnvironment('SAVE_SCREENSHOTS')) {
      final loader = FontLoader('Roboto')
        ..addFont(
          Future.value(
            ByteData.sublistView(
              await File('C:/Windows/Fonts/arial.ttf').readAsBytes(),
            ),
          ),
        );
      await loader.load();
    }
  });

  testWidgets('evidence: authentication, validation, navigation and logout', (
    tester,
  ) async {
    await support.startApp(tester);
    await capture(tester, '01_login', key: support.captureKey);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'account-a@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'wrong-password',
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.pumpAndSettle();
    expect(find.text('Login failed: invalid-credential'), findsOneWidget);
    await capture(tester, '02_invalid_login', key: support.captureKey);
    await tester.pump(const Duration(seconds: 5));
    await tester.tap(find.text("Don't have an account? Register"));
    await tester.pumpAndSettle();
    await capture(tester, '03_register', key: support.captureKey);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'evidence-a@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'evidence-password',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirm Password'),
      'different-password',
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Register'));
    await tester.pumpAndSettle();
    expect(find.text('Passwords do not match.'), findsOneWidget);
    await capture(tester, '04_password_mismatch', key: support.captureKey);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirm Password'),
      'evidence-password',
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Register'));
    await tester.pumpAndSettle();
    expect(find.byType(MainScreen), findsOneWidget);
    expect(find.text('Welcome, evidence-a@example.com!'), findsOneWidget);
    await capture(tester, '05_dashboard_account_a', key: support.captureKey);
    await selectTab(tester, 3);
    expect(find.text('evidence-a@example.com'), findsOneWidget);
    expect(find.text('uid-evidence-a@example.com'), findsOneWidget);
    await capture(tester, '06_profile_account_a', key: support.captureKey);
    await selectTab(tester, 1);
    await tester.enterText(
      find.widgetWithText(TextField, 'First Number'),
      '20',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Second Number'),
      '5',
    );
    await tester.tap(find.widgetWithText(ElevatedButton, '+'));
    await tester.pump();
    expect(find.text('25.0'), findsOneWidget);
    await capture(tester, '07_calculator', key: support.captureKey);
    await selectTab(tester, 0);
    await selectTab(tester, 1);
    expect(find.text('25.0'), findsOneWidget);
    await selectTab(tester, 2);
    await support.createPost(tester, 'My Firebase authentication activity');
    final card = find.byType(Card).first;
    await tester.tap(find.descendant(of: card, matching: find.text('Like')));
    await tester.enterText(
      find.descendant(of: card, matching: find.byType(TextField)),
      'Activity checked!',
    );
    await tester.tap(
      find.descendant(of: card, matching: find.byTooltip('Send comment')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Liked'), findsOneWidget);
    expect(find.text('Activity checked!'), findsOneWidget);
    await capture(tester, '08_social_interactions', key: support.captureKey);
    await selectTab(tester, 3);
    await tester.ensureVisible(find.text('Logout'));
    await tester.tap(find.text('Logout'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(MainScreen), findsNothing);
    await capture(tester, '09_logout', key: support.captureKey);
    await tester.tap(find.text("Don't have an account? Register"));
    await tester.pumpAndSettle();
    for (final label in ['Email', 'Password', 'Confirm Password']) {
      await tester.enterText(
        find.widgetWithText(TextFormField, label),
        label == 'Email' ? 'evidence-a@example.com' : 'evidence-password',
      );
    }
    await tester.tap(find.widgetWithText(ElevatedButton, 'Register'));
    await tester.pumpAndSettle();
    expect(
      find.text('Registration failed: email-already-in-use'),
      findsOneWidget,
    );
    await capture(tester, '10_existing_email', key: support.captureKey);
  });

  testWidgets('evidence: CRUD and two-account record separation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(600, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final auth = TestAuth();
    final db = TestFirestore();
    Future<void> openAccount(String uid) async {
      auth.currentUser = TestUser(uid, '$uid@example.com');
      await renderPage(
        tester,
        StudentCrudPage(key: ValueKey(uid), auth: auth, firestore: db),
      );
    }

    Future<void> addStudent(String name, String course) async {
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Student Name'),
        name,
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Course'),
        course,
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Student'));
      await tester.pumpAndSettle();
    }

    await openAccount('account-a');
    await addStudent('Alex Reyes', 'BSIT');
    await addStudent('Bea Santos', 'BSIT');
    await addStudent('Carlo Cruz', 'BSCS');
    expect(db.records('users/account-a/students').records.length, 3);
    await capture(tester, '11_account_a_three_students');
    final first = find.byKey(const ValueKey('student-0'));
    await tester.tap(
      find.descendant(of: first, matching: find.byTooltip('Edit')),
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Course'),
      'BSCS',
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Update Student'));
    await tester.pumpAndSettle();
    expect(
      db.records('users/account-a/students').records['student-0']!['course'],
      'BSCS',
    );
    await capture(tester, '12_account_a_updated_student');
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('student-2')),
        matching: find.byTooltip('Delete'),
      ),
    );
    await tester.pumpAndSettle();
    await capture(tester, '13_confirm_delete');
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(db.records('users/account-a/students').records.length, 2);
    expect(find.text('Carlo Cruz'), findsNothing);
    await capture(tester, '14_account_a_after_delete');
    await openAccount('account-b');
    expect(find.text('No student records yet.'), findsOneWidget);
    expect(find.text('Alex Reyes'), findsNothing);
    await capture(tester, '15_account_b_empty');
    await addStudent('Dana Lim', 'BSIT');
    expect(db.records('users/account-b/students').records.length, 1);
    await capture(tester, '16_account_b_own_student');
    await openAccount('account-a');
    expect(find.text('Alex Reyes'), findsOneWidget);
    expect(find.text('Bea Santos'), findsOneWidget);
    expect(find.text('Dana Lim'), findsNothing);
    await capture(tester, '17_account_a_records_retained');
  });

  testWidgets('evidence: upload UI writes metadata to each account UID', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(600, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = TestFirestore();
    final auth = TestAuth();
    for (final uid in ['account-a', 'account-b']) {
      auth.currentUser = TestUser(uid, '$uid@example.com');
      await renderPage(
        tester,
        ImageUploadPage(
          key: ValueKey(uid),
          imagePicker: EvidencePicker(),
          uploadService: EvidenceUploadService(),
          auth: auth,
          firestore: db,
        ),
      );
      await tester.tap(find.text('Select Image'));
      await tester.pumpAndSettle();
      expect(find.text('activity_upload.png'), findsOneWidget);
      await capture(
        tester,
        uid == 'account-a'
            ? '18_select_image_account_a'
            : '20_select_image_account_b',
      );
      await tester.tap(find.text('Upload Image'));
      await tester.pumpAndSettle();
      expect(
        find.text('Image uploaded and linked to your account!'),
        findsOneWidget,
      );
      final record = db.records('users/$uid/uploads').records.values.single;
      expect(record['publicId'], 'automated-evidence/sample');
      expect(
        record['imageUrl'],
        'https://res.cloudinary.com/demo/image/upload/sample.jpg',
      );
      await tester.drag(find.byType(ListView), const Offset(0, -350));
      await tester.pumpAndSettle();
      await capture(
        tester,
        uid == 'account-a'
            ? '19_upload_result_account_a'
            : '21_upload_result_account_b',
      );
    }
    expect(db.records('users/account-a/uploads').records.length, 1);
    expect(db.records('users/account-b/uploads').records.length, 1);
  });
}
