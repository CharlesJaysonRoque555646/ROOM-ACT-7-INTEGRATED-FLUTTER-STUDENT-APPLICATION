// These sealed Firestore interfaces are implemented only by isolated test doubles.
// ignore_for_file: subtype_of_sealed_class

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

import '../student_crud_page_test.dart' show MemoryStudents;

// Isolated doubles verify UI and account paths; they do not verify live rules.
class TestUser extends Fake implements User {
  TestUser(this.uid, this.email, {this.isAnonymous = false});

  @override
  final String uid;
  @override
  final String? email;
  @override
  final bool isAnonymous;
}

class TestCredential extends Fake implements UserCredential {
  TestCredential(this.user);
  @override
  final User user;
}

class TestAuth extends Fake implements FirebaseAuth {
  final accounts = <String, String>{'account-a@example.com': 'test-password'};
  final changes = StreamController<User?>.broadcast();
  @override
  User? currentUser;
  Completer<void>? loginGate;
  int signInCalls = 0;
  bool failSignOut = false;

  @override
  Stream<User?> authStateChanges() async* {
    yield currentUser;
    yield* changes.stream;
  }

  void changeUser(User? user) {
    currentUser = user;
    changes.add(user);
  }

  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    signInCalls++;
    if (loginGate != null) await loginGate!.future;
    if (accounts[email] != password) {
      throw FirebaseAuthException(code: 'invalid-credential');
    }
    final user = TestUser('uid-$email', email);
    changeUser(user);
    return TestCredential(user);
  }

  @override
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    if (accounts.containsKey(email)) {
      throw FirebaseAuthException(code: 'email-already-in-use');
    }
    accounts[email] = password;
    final user = TestUser('uid-$email', email);
    changeUser(user);
    return TestCredential(user);
  }

  @override
  Future<void> signOut() async {
    if (failSignOut) {
      throw FirebaseAuthException(code: 'network-request-failed');
    }
    changeUser(null);
  }
}

class TestFirestore extends Fake implements FirebaseFirestore {
  final collections = <String, MemoryStudents>{};

  MemoryStudents records(String path) =>
      collections.putIfAbsent(path, MemoryStudents.new);

  @override
  CollectionReference<Map<String, dynamic>> collection(String path) =>
      TestCollection(this, path);
}

class TestCollection extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  TestCollection(this.db, this.path);
  final TestFirestore db;
  @override
  final String path;

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) =>
      TestDocument(db, '${this.path}/${path ?? 'auto'}');
}

class TestDocument extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  TestDocument(this.db, this.path);
  final TestFirestore db;
  @override
  final String path;

  @override
  CollectionReference<Map<String, dynamic>> collection(String path) =>
      db.records('${this.path}/$path');
}
