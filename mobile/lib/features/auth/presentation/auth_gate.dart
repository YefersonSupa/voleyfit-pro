import 'package:flutter/material.dart';

import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';
import 'login_screen.dart';

typedef AuthenticatedBuilder = Widget Function(BuildContext context, AuthUser user);

/// Enrutador reactivo que redirige automáticamente entre Login y la App según el estado de Firebase Auth.
class AuthGate extends StatelessWidget {
  final AuthRepository authRepository;
  final AuthenticatedBuilder authenticatedBuilder;

  const AuthGate({
    super.key,
    required this.authRepository,
    required this.authenticatedBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthUser?>(
      stream: authRepository.authStateChanges,
      initialData: authRepository.currentUser,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            snapshot.data == null) {
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Conectando con VoleyFit Pro...'),
                ],
              ),
            ),
          );
        }

        final user = snapshot.data;
        if (user != null) {
          return authenticatedBuilder(context, user);
        }

        return LoginScreen(authRepository: authRepository);
      },
    );
  }
}
