import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voleyfit_mobile/features/ai_coach/domain/ai_provider_config.dart';
import 'package:voleyfit_mobile/features/ai_coach/domain/athlete_context_assembler.dart';
import 'package:voleyfit_mobile/features/athlete/domain/athlete_models.dart';
import 'package:voleyfit_mobile/features/auth/domain/auth_user.dart';
import 'package:voleyfit_mobile/features/workouts/domain/workout_models.dart';

void main() {
  group('AthleteContextAssembler & AiProviderSettings Tests', () {
    test('inyecta datos biométricos, pesos levantados, dieta y catálogo VoleyFit', () {
      const user = AuthUser(
        uid: 'u_test_1',
        email: 'yeferson@unsaac.edu.pe',
        displayName: 'Yeferson Supa',
      );
      final exam = MedicalExam.defaultBaseline().copyWith(
        weightKg: '57.4',
        armCm: '26.0',
      );
      final weights = [
        WeightLogEntry(
          id: 'log_1',
          exId: 'd1-ex1',
          exerciseName: 'Press de Banca Plano',
          weight: '40 kg',
          reps: '10',
          notes: 'Subiendo carga',
          dateLabel: '29 nov 2026',
          createdAt: DateTime(2026, 11, 29),
        ),
      ];

      final prompt = AthleteContextAssembler.buildFullSystemContext(
        user: user,
        currentExam: exam,
        weightLogs: weights,
        nutritionChecks: const {'desayuno': true, 'cena': false},
      );

      expect(prompt, contains('Yeferson Supa'));
      expect(prompt, contains('57.4 kg'));
      expect(prompt, contains('26.0 cm'));
      expect(prompt, contains('Press de Banca Plano: 40 kg x 10 reps'));
      expect(prompt, contains('desayuno: Completado'));
      expect(prompt, contains('RUTINA GIMNASIO (7 Días)'));
      expect(prompt, contains('RUTINA EN CASA (7 Días)'));
      expect(prompt, contains('ENFOQUE EXCLUSIVO EN GIMNASIO, VÓLEY Y NUTRICIÓN DEPORTIVA'));
    });

    test('parseResponse extrae bloque JSON médico y limpia el texto Markdown visible', () {
      const rawResponse = '''
### 📋 Excelente Progreso Corporal
Subiste casi 1 kg limpio manteniendo tu porcentaje de grasa controlado.

```voleyfit_medical_exam
{
  "date": "2026-12-01",
  "weight": "56.8",
  "fat": "8.4",
  "muscle": "29.5 kg",
  "arm": "26.2",
  "thigh": "44.5"
}
```
''';

      final parsed = AthleteContextAssembler.parseResponse(
        rawResponse,
        fallbackBaseline: MedicalExam.defaultBaseline(),
      );

      expect(parsed.displayMarkdown, isNot(contains('voleyfit_medical_exam')));
      expect(parsed.displayMarkdown, contains('Excelente Progreso Corporal'));
      expect(parsed.extractedExam, isNotNull);
      expect(parsed.extractedExam!.date, '2026-12-01');
      expect(parsed.extractedExam!.weightKg, '56.8');
      expect(parsed.extractedExam!.bodyFatPercent, '8.4');
      expect(parsed.extractedExam!.muscleMass, '29.5 kg');
      expect(parsed.extractedExam!.armCm, '26.2');
      expect(parsed.extractedExam!.thighCm, '44.5');
      // Conserva fallback de campos no presentes en el reporte parcial
      expect(parsed.extractedExam!.heightCm, '172.0');
    });

    test('AiProviderSettings persiste proveedor, modelo elegido y API key por usuario', () async {
      SharedPreferences.setMockInitialValues({});
      const uid = 'atleta_123';

      const geminiSettings = AiProviderSettings(
        provider: AiProviderType.gemini,
        apiKey: 'AIzaTestKey123',
        modelName: 'gemini-4-carbon',
        thinkingLevel: 'high',
      );
      await AiProviderSettings.saveForUser(uid, geminiSettings);

      final loaded = await AiProviderSettings.loadForUser(uid);
      expect(loaded.provider, AiProviderType.gemini);
      expect(loaded.apiKey, 'AIzaTestKey123');
      expect(loaded.modelName, 'gemini-4-carbon');
      expect(loaded.thinkingLevel, 'high');
      expect(
        AiProviderSettings.allowedThinkingLevels('gemini-4-carbon'),
        isNot(contains('xhigh')),
      );
      expect(
        AiProviderSettings.allowedThinkingLevels('gemini-4-hydrogen'),
        contains('xhigh'),
      );
      expect(
        AiProviderSettings.allowedThinkingLevels('gemini-3.5-flash-lite'),
        contains('minimal'),
      );

      const openaiSettings = AiProviderSettings(
        provider: AiProviderType.openAi,
        apiKey: 'sk-test-openai',
        modelName: 'gpt-4o',
      );
      await AiProviderSettings.saveForUser(uid, openaiSettings);

      final loadedOpenAi = await AiProviderSettings.loadForUser(uid);
      expect(loadedOpenAi.provider, AiProviderType.openAi);
      expect(loadedOpenAi.apiKey, 'sk-test-openai');
      expect(loadedOpenAi.modelName, 'gpt-4o');
    });
  });
}
