import 'dart:async';

import '../../../core/error/app_exceptions.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';

/// Repositorio de autenticación en memoria para pruebas automatizadas y modo offline demo.
class MockAuthRepository implements AuthRepository {
  final _controller = StreamController<AuthUser?>.broadcast();
  AuthUser? _currentUser;
  final Map<String, AuthUser> _registeredUsers = {};
  final Map<String, String> _passwords = {};

  MockAuthRepository({AuthUser? initialUser}) {
    _currentUser = initialUser;
    const demoUser = AuthUser(
      uid: 'voleyfit_demo_atleta',
      email: 'demo@unsaac.edu.pe',
      displayName: 'Yeferson Supa',
    );
    _registeredUsers['demo@unsaac.edu.pe'] = demoUser;
    _passwords['demo@unsaac.edu.pe'] = 'password123';
  }

  @override
  Stream<AuthUser?> get authStateChanges async* {
    yield _currentUser;
    yield* _controller.stream;
  }

  @override
  AuthUser? get currentUser => _currentUser;

  @override
  Future<AuthUser> registerWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  }) async {
    await Future.delayed(const Duration(milliseconds: 120));

    if (!email.contains('@')) {
      throw const AuthException(
        'El formato del correo no es válido.',
        code: 'invalid-email',
      );
    }
    if (password.length < 6) {
      throw const AuthException(
        'La contraseña debe tener al menos 6 caracteres.',
        code: 'weak-password',
      );
    }

    final normalized = email.trim().toLowerCase();
    if (_registeredUsers.containsKey(normalized)) {
      throw const AuthException(
        'El correo electrónico ya se encuentra registrado.',
        code: 'email-already-in-use',
      );
    }

    final user = AuthUser(
      uid: 'mock_uid_${normalized.hashCode.abs()}',
      email: email.trim(),
      displayName: displayName ?? email.split('@').first,
    );
    _registeredUsers[normalized] = user;
    _passwords[normalized] = password;
    _currentUser = user;
    _controller.add(user);
    return user;
  }

  @override
  Future<AuthUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    await Future.delayed(const Duration(milliseconds: 120));

    if (!email.contains('@')) {
      throw const AuthException(
        'El formato del correo no es válido.',
        code: 'invalid-email',
      );
    }

    final normalized = email.trim().toLowerCase();
    if (_registeredUsers.containsKey(normalized)) {
      if (_passwords[normalized] != password) {
        throw const AuthException(
          'Correo electrónico o contraseña incorrectos.',
          code: 'invalid-credential',
        );
      }
      final user = _registeredUsers[normalized]!;
      _currentUser = user;
      _controller.add(user);
      return user;
    }

    throw const AuthException(
      'Correo electrónico o contraseña incorrectos.',
      code: 'invalid-credential',
    );
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    await Future.delayed(const Duration(milliseconds: 100));
    if (!email.contains('@')) {
      throw const AuthException(
        'El formato del correo no es válido.',
        code: 'invalid-email',
      );
    }
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _controller.add(null);
  }
}
