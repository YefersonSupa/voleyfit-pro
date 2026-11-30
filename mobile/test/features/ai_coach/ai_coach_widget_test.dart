import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voleyfit_mobile/features/ai_coach/data/in_memory_ai_coach_repository.dart';
import 'package:voleyfit_mobile/features/ai_coach/domain/ai_provider_config.dart';
import 'package:voleyfit_mobile/features/ai_coach/presentation/ai_settings_dialog.dart';
import 'package:voleyfit_mobile/features/athlete/data/in_memory_athlete_repository.dart';
import 'package:voleyfit_mobile/features/athlete/domain/athlete_models.dart';
import 'package:voleyfit_mobile/features/auth/data/mock_auth_repository.dart';
import 'package:voleyfit_mobile/features/auth/domain/auth_user.dart';
import 'package:voleyfit_mobile/features/workouts/data/in_memory_workout_repository.dart';
import 'package:voleyfit_mobile/main.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('es', null);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  const testUser = AuthUser(
    uid: 'voleyfit_ai_tester',
    email: 'yeferson@unsaac.edu.pe',
    displayName: 'Yeferson Supa',
  );

  group('Coach IA Universal Widget Tests', () {
    testWidgets('abre el Coach IA desde FAB, envía consulta y configura modelo', (tester) async {
      final authRepo = MockAuthRepository(initialUser: testUser);
      final aiRepo = InMemoryAiCoachRepository();

      await tester.pumpWidget(
        VoleyFitApp(
          authRepository: authRepo,
          workoutRepository: InMemoryWorkoutRepository(),
          athleteRepository: InMemoryAthleteRepository(),
          aiCoachRepository: aiRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Verifica el Botón Flotante
      final fab = find.byKey(const Key('ai_coach_fab'));
      expect(fab, findsOneWidget);

      await tester.tap(fab);
      await tester.pumpAndSettle();

      expect(find.text('Coach VoleyFit IA'), findsOneWidget);
      expect(find.text('Tu Coach Biomecánico Personal'), findsOneWidget);

      // Abre configuración de proveedor y modelo
      await tester.tap(find.byKey(const Key('ai_settings_btn')));
      await tester.pumpAndSettle();

      expect(find.text('Enlazar tu IA de Confianza'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('ai_api_key_input')), 'AIzaDemo123');
      final carbonChip = find.text('gemini-4-carbon');
      await tester.ensureVisible(carbonChip);
      await tester.tap(carbonChip);
      await tester.pumpAndSettle();
      final saveBtn = find.byKey(const Key('save_ai_settings_btn'));
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(find.textContaining('gemini-4-carbon'), findsWidgets);

      // Envía consulta técnica
      await tester.enterText(
        find.byKey(const Key('ai_prompt_input')),
        '¿Con qué sustituyo la Prensa 45°?',
      );
      await tester.tap(find.byKey(const Key('ai_send_btn')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Sentadilla Búlgara'), findsWidgets);
      expect(find.textContaining('Ver técnica de Sentadilla Búlgara'), findsOneWidget);
    });

    testWidgets('auto-actualiza la Ficha Médica desde una respuesta con examen nutricional', (tester) async {
      final authRepo = MockAuthRepository(initialUser: testUser);
      final athleteRepo = InMemoryAthleteRepository();
      final aiRepo = InMemoryAiCoachRepository();

      // Simula una evaluación nutricional con foto subida previamente al chat
      final sentMsg = await tester.runAsync(() async {
        return aiRepo.sendMessage(
          uid: testUser.uid,
          prompt: 'Analiza los resultados de mi examen nutricionista',
          imageBytes: Uint8List.fromList([
            0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
            0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
            0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
            0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
            0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
            0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
          ]),
          fullSystemContext: '',
          history: const [],
          settings: const AiProviderSettings(
            provider: AiProviderType.gemini,
            apiKey: 'AIzaDemo123',
            modelName: 'gemini-4-hydrogen',
          ),
          currentExam: MedicalExam.defaultBaseline(),
        );
      });

      await tester.pumpWidget(
        VoleyFitApp(
          authRepository: authRepo,
          workoutRepository: InMemoryWorkoutRepository(),
          athleteRepository: athleteRepo,
          aiCoachRepository: aiRepo,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('ai_coach_fab')));
      await tester.pumpAndSettle();

      final applyBtn = find.byKey(Key('apply_exam_btn_${sentMsg!.id}'));
      await tester.ensureVisible(applyBtn);
      await tester.pumpAndSettle();
      expect(applyBtn, findsOneWidget);

      await tester.tap(applyBtn);
      await tester.pumpAndSettle();

      expect(find.text('Ficha Médica Actualizada'), findsOneWidget);
      final updatedExam = await athleteRepo.getMedicalExamStream(testUser.uid).first;
      expect(updatedExam.weightKg, '56.2');
      expect(updatedExam.armCm, '25.6');
    });

    testWidgets('AiSettingsDialog prueba la conexión en vivo y muestra éxito o error', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AiSettingsDialog(
              uid: testUser.uid,
              initialSettings: const AiProviderSettings(
                provider: AiProviderType.gemini,
                apiKey: 'AIzaTestKeyOk',
                modelName: 'gemini-4-hydrogen',
              ),
              onTestConnection: (settings) async => 'CONEXION OK',
            ),
          ),
        ),
      );

      final testBtn = find.byKey(const Key('test_ai_connection_btn'));
      await tester.ensureVisible(testBtn);
      await tester.pumpAndSettle();

      await tester.tap(testBtn);
      await tester.pumpAndSettle();

      expect(find.textContaining('Conectado a Gemini (gemini-4-hydrogen): "CONEXION OK"'), findsOneWidget);
    });
  });
}
