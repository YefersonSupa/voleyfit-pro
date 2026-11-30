import 'package:flutter_test/flutter_test.dart';
import 'package:voleyfit_mobile/core/error/app_exceptions.dart';
import 'package:voleyfit_mobile/features/auth/data/mock_auth_repository.dart';

void main() {
  group('MockAuthRepository Tests', () {
    late MockAuthRepository repo;

    setUp(() {
      repo = MockAuthRepository();
    });

    test('inicia sin usuario autenticado por defecto', () {
      expect(repo.currentUser, isNull);
    });

    test('permite iniciar sesión con usuario demo precargado', () async {
      final user = await repo.signInWithEmailAndPassword(
        email: 'demo@unsaac.edu.pe',
        password: 'password123',
      );
      expect(user.email, 'demo@unsaac.edu.pe');
      expect(repo.currentUser?.uid, 'voleyfit_demo_atleta');
    });

    test('lanza AuthException con credenciales inválidas', () async {
      expect(
        () => repo.signInWithEmailAndPassword(
          email: 'demo@unsaac.edu.pe',
          password: 'wrong',
        ),
        throwsA(isA<AuthException>()),
      );
    });

    test('permite registrar nuevo atleta y cerrar sesión', () async {
      final user = await repo.registerWithEmailAndPassword(
        email: 'atleta@unsaac.edu.pe',
        password: 'password123',
        displayName: 'Atleta Test',
      );
      expect(user.displayName, 'Atleta Test');
      expect(repo.currentUser, isNotNull);

      await repo.signOut();
      expect(repo.currentUser, isNull);
    });
  });
}
