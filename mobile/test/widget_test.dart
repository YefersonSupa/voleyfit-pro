import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:voleyfit_mobile/features/athlete/data/in_memory_athlete_repository.dart';
import 'package:voleyfit_mobile/features/auth/data/mock_auth_repository.dart';
import 'package:voleyfit_mobile/features/auth/domain/auth_user.dart';
import 'package:voleyfit_mobile/features/workouts/data/in_memory_workout_repository.dart';
import 'package:voleyfit_mobile/features/workouts/domain/workout_models.dart';
import 'package:voleyfit_mobile/features/workouts/presentation/widgets/weight_log_dialog.dart';
import 'package:voleyfit_mobile/main.dart';

class _SlowOfflineWorkoutRepo extends InMemoryWorkoutRepository {
  @override
  Future<void> saveWeightLog(String uid, WeightLogEntry entry) async {
    // Simula Firestore esperando confirmación remota cuando el celular está en modo offline
    await Future.delayed(const Duration(seconds: 5));
    await super.saveWeightLog(uid, entry);
  }
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('es', null);
  });

  group('VoleyFit Pro End-to-End Widget Tests', () {
    testWidgets('renderiza pantalla de login y valida campos vacíos', (tester) async {
      final authRepo = MockAuthRepository();
      await tester.pumpWidget(
        VoleyFitApp(
          authRepository: authRepo,
          workoutRepository: InMemoryWorkoutRepository(),
          athleteRepository: InMemoryAthleteRepository(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('VoleyFit Pro'), findsOneWidget);
      await tester.tap(find.byKey(const Key('login_submit_btn')));
      await tester.pump();

      expect(find.text('Ingresa tu correo electrónico'), findsOneWidget);
      expect(find.text('Ingresa tu contraseña'), findsOneWidget);
    });

    testWidgets('navega por las 4 pestañas principales, alterna Gym/Casa y cambia tema', (tester) async {
      const demoUser = AuthUser(
        uid: 'voleyfit_demo_atleta',
        email: 'demo@unsaac.edu.pe',
        displayName: 'Yeferson Supa',
      );
      final authRepo = MockAuthRepository(initialUser: demoUser);

      await tester.pumpWidget(
        VoleyFitApp(
          authRepository: authRepo,
          workoutRepository: InMemoryWorkoutRepository(),
          athleteRepository: InMemoryAthleteRepository(),
        ),
      );
      await tester.pumpAndSettle();

      // Verifica pantalla Rutina y Temporizador
      expect(find.text('VoleyFit Pro · Rutinas'), findsOneWidget);
      expect(find.byKey(const Key('timer_display')), findsOneWidget);

      // Cambia a modo En Casa
      await tester.tap(find.text('En Casa (Sin Material)'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Torso Hipertrofia Corporal'), findsOneWidget);

      // Cambia a pestaña Bitácora
      await tester.tap(find.text('Bitácora'));
      await tester.pumpAndSettle();
      expect(find.text('Resumen & PRs'), findsOneWidget);

      // Cambia a pestaña Vóley/Dieta
      await tester.tap(find.text('Vóley/Dieta'));
      await tester.pumpAndSettle();
      expect(find.text('Calentamiento Oficial Pre-Partido'), findsOneWidget);

      // Cambia a pestaña Perfil
      await tester.tap(find.text('Perfil'));
      await tester.pumpAndSettle();
      expect(find.text('Yeferson Supa'), findsOneWidget);

      // Alterna Tema Oscuro <-> Claro sin excepciones
      await tester.tap(find.byKey(const Key('theme_toggle_btn')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('WeightLogDialog muestra feedback de Doble Progresión y no se congela en offline', (tester) async {
      final slowRepo = _SlowOfflineWorkoutRepo();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (_) => WeightLogDialog(
                      uid: 'u1',
                      exId: 'd1-ex1',
                      exerciseName: 'Press de Banca',
                      repsMin: 8,
                      repsMax: 12,
                      workoutRepository: slowRepo,
                    ),
                  );
                },
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('log_weight_field')), '35 kg');
      await tester.enterText(find.byKey(const Key('log_reps_field')), '12');
      await tester.pump();

      expect(find.textContaining('¡Tope alcanzado (12 reps)!'), findsOneWidget);

      await tester.tap(find.byKey(const Key('log_submit_btn')));
      // Avanza 3 segundos para disparar el timeout defensivo de 2s en offline
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // El diálogo se cerró y mostró la notificación offline
      expect(find.text('Registrar Marca'), findsNothing);
      expect(find.textContaining('Guardado en modo offline'), findsOneWidget);
      // Limpia el timer pendiente del repositorio lento simulado
      await tester.pump(const Duration(seconds: 3));
    });
  });
}
