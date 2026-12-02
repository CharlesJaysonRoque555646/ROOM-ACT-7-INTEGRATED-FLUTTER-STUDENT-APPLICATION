import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roque_navigation_app/auth_gate.dart';
import 'package:roque_navigation_app/image_upload_page.dart';
import 'package:roque_navigation_app/login_screen.dart';
import 'package:roque_navigation_app/main.dart';
import 'package:roque_navigation_app/main_screen.dart';
import 'package:roque_navigation_app/student_crud_page.dart';

import 'integration_flow_test.dart' show selectTab;
import 'social_feed_test.dart' as support;
import 'support/test_firebase.dart';

void main() {
  testWidgets('a saved anonymous session cannot open the dashboard', (
    tester,
  ) async {
    final auth = TestAuth()
      ..currentUser = TestUser('old-anonymous', null, isAnonymous: true);
    await tester.pumpWidget(StudentApp(auth: auth));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(MainScreen), findsNothing);
  });

  testWidgets('a saved registered session opens its dashboard', (tester) async {
    final auth = TestAuth()
      ..currentUser = TestUser('account-a', 'account-a@example.com');
    await tester.pumpWidget(StudentApp(auth: auth));
    await tester.pumpAndSettle();
    expect(find.text('Welcome, account-a@example.com!'), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
  });

  testWidgets('registering an existing email displays the Firebase error', (
    tester,
  ) async {
    await support.startApp(tester);
    await tester.tap(find.text("Don't have an account? Register"));
    await tester.pumpAndSettle();
    for (final entry in {
      'Email': 'account-a@example.com',
      'Password': 'test-password',
      'Confirm Password': 'test-password',
    }.entries) {
      await tester.enterText(
        find.widgetWithText(TextFormField, entry.key),
        entry.value,
      );
    }
    await tester.tap(find.widgetWithText(ElevatedButton, 'Register'));
    await tester.pumpAndSettle();
    expect(
      find.text('Registration failed: email-already-in-use'),
      findsOneWidget,
    );
    expect(support.testAuth.currentUser, isNull);
  });

  testWidgets('login locks the form and prevents duplicate requests', (
    tester,
  ) async {
    await support.startApp(tester);
    final gate = Completer<void>();
    support.testAuth.loginGate = gate;
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'account-a@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'test-password',
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.pump();
    expect(find.text('Logging in...'), findsOneWidget);
    expect(
      tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
      isNull,
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    expect(support.testAuth.signInCalls, 1);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byType(MainScreen), findsOneWidget);
  });

  testWidgets(
    'account switch discards pushed routes and previous social state',
    (tester) async {
      await support.startApp(tester);
      await support.login(tester);
      await selectTab(tester, 2);
      await support.createPost(tester, 'Private session draft');
      await selectTab(tester, 0);
      await tester.scrollUntilVisible(find.text('Upload Image'), 200);
      await tester.tap(find.text('Upload Image'));
      await tester.pumpAndSettle();
      expect(find.byType(ImageUploadPage), findsOneWidget);
      support.testAuth.changeUser(
        TestUser('account-b', 'account-b@example.com'),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ImageUploadPage), findsNothing);
      expect(find.text('Welcome, account-b@example.com!'), findsOneWidget);
      await selectTab(tester, 2);
      expect(find.text('Private session draft'), findsNothing);
      support.testAuth.changeUser(null);
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(MainScreen), findsNothing);
      expect(
        Navigator.of(tester.element(find.byType(LoginScreen))).canPop(),
        isFalse,
      );
    },
  );

  testWidgets('logout failure leaves the account open and allows retry', (
    tester,
  ) async {
    await support.startApp(tester);
    await support.login(tester);
    support.testAuth.failSignOut = true;
    await selectTab(tester, 3);
    await tester.ensureVisible(find.text('Logout'));
    await tester.tap(find.text('Logout'));
    await tester.pumpAndSettle();
    expect(find.text('Unable to sign out. Please retry.'), findsOneWidget);
    expect(find.byType(MainScreen), findsOneWidget);
    expect(
      tester
          .widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Logout'))
          .onPressed,
      isNotNull,
    );
  });

  testWidgets(
    'student records resolve through each signed-in UID and persist on return',
    (tester) async {
      final db = TestFirestore();
      final auth = TestAuth()
        ..currentUser = TestUser('account-a', 'account-a@example.com');
      Future<void> openAccount(String uid) async {
        auth.currentUser = TestUser(uid, '$uid@example.com');
        await tester.pumpWidget(
          MaterialApp(
            home: StudentCrudPage(
              key: ValueKey(uid),
              auth: auth,
              firestore: db,
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await openAccount('account-a');
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Student Name'),
        'Alex Reyes',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Course'),
        'BSIT',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Student'));
      await tester.pumpAndSettle();
      expect(
        db.records('users/account-a/students').records.values.single['name'],
        'Alex Reyes',
      );
      await openAccount('account-b');
      expect(find.text('Alex Reyes'), findsNothing);
      expect(find.text('No student records yet.'), findsOneWidget);
      await openAccount('account-a');
      expect(find.text('Alex Reyes'), findsOneWidget);
    },
  );

  testWidgets('authentication stream errors do not show account content', (
    tester,
  ) async {
    final auth = TestAuth();
    await tester.pumpWidget(MaterialApp(home: AuthGate(auth: auth)));
    await tester.pumpAndSettle();
    auth.changes.addError(StateError('offline'));
    await tester.pumpAndSettle();
    expect(find.text('Unable to check your login session.'), findsOneWidget);
    expect(find.byType(MainScreen), findsNothing);
  });
}
