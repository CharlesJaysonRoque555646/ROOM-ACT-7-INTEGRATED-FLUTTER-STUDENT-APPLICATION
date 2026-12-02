import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'login_screen.dart';
import 'main_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key, this.auth});

  final FirebaseAuth? auth;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final FirebaseAuth auth = widget.auth ?? FirebaseAuth.instance;
  late final Stream<User?> authStream = auth.authStateChanges();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: authStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(child: Text('Unable to check your login session.')),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;
        final signedIn = user != null && !user.isAnonymous;
        // Discard the entire account's route stack when the session changes,
        // including Student Records, Upload Image and open registration routes.
        return Navigator(
          key: ValueKey(signedIn ? user.uid : 'signed-out'),
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            builder: (_) => signedIn
                ? MainScreen(key: ValueKey(user.uid), user: user, auth: auth)
                : LoginScreen(auth: auth),
          ),
        );
      },
    );
  }
}
