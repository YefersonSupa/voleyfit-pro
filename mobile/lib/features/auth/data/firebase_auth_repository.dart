import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:firebase_core/firebase_core.dart';

import '../../../core/config/app_config.dart';
import '../../../core/error/app_exceptions.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';

class FirebaseAuthRepository implements AuthRepository {
  final fb.FirebaseAuth _firebaseAuth;

  FirebaseAuthRepository({fb.FirebaseAuth? firebaseAuth})
    : _firebaseAuth = firebaseAuth ?? fb.FirebaseAuth.instance;

  AuthUser? _mapFirebaseUser(fb.User? user) {
    if (user == null) return null;
    return AuthUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName,
      photoUrl: user.photoURL,
    );
  }

  @override
  Stream<AuthUser?> get authStateChanges =>
      _firebaseAuth.authStateChanges().map(_mapFirebaseUser);

  @override
  AuthUser? get currentUser => _mapFirebaseUser(_firebaseAuth.currentUser);

  @override
  Future<AuthUser> registerWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  }) async {
    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = credential.user;
      if (user == null) {
        throw const AuthException('No se pudo crear la cuenta de atleta.');
      }

      if (displayName != null && displayName.isNotEmpty) {
        await user.updateDisplayName(displayName);
      }

      try {
        if (Firebase.apps.isNotEmpty) {
          await FirebaseFirestore.instance
              .collection(AppConfig.firestoreRootCollection)
              .doc(user.uid)
              .set({
                'uid': user.uid,
                'email': user.email,
                'nombre': displayName ?? user.email?.split('@').first,
                'creado': FieldValue.serverTimestamp(),
                'ultimaConexion': FieldValue.serverTimestamp(),
              }, SetOptions(merge: true));
        }
      } catch (_) {}

      return _mapFirebaseUser(user)!;
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(
        FirebaseAuthErrorHandler.getErrorMessage(e.code, e.message),
        code: e.code,
      );
    } catch (e) {
      throw AuthException('Error inesperado durante el registro: $e');
    }
  }

  @override
  Future<AuthUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = credential.user;
      if (user == null) {
        throw const AuthException('No se pudo autenticar al usuario.');
      }

      try {
        if (Firebase.apps.isNotEmpty) {
          await FirebaseFirestore.instance
              .collection(AppConfig.firestoreRootCollection)
              .doc(user.uid)
              .set({
                'uid': user.uid,
                'email': user.email,
                'ultimaConexion': FieldValue.serverTimestamp(),
              }, SetOptions(merge: true));
        }
      } catch (_) {}

      return _mapFirebaseUser(user)!;
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(
        FirebaseAuthErrorHandler.getErrorMessage(e.code, e.message),
        code: e.code,
      );
    } catch (e) {
      throw AuthException('Error inesperado al iniciar sesión: $e');
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: email.trim());
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(
        FirebaseAuthErrorHandler.getErrorMessage(e.code, e.message),
        code: e.code,
      );
    } catch (e) {
      throw AuthException('Error al enviar correo de recuperación: $e');
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _firebaseAuth.signOut();
    } catch (e) {
      throw AuthException('Error al cerrar sesión: $e');
    }
  }
}
