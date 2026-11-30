import 'package:flutter_test/flutter_test.dart';
import 'package:voleyfit_mobile/features/athlete/data/athlete_seed_data.dart';
import 'package:voleyfit_mobile/features/athlete/data/in_memory_athlete_repository.dart';
import 'package:voleyfit_mobile/features/athlete/domain/athlete_models.dart';

void main() {
  group('MedicalExam & AthleteRepository Tests', () {
    late InMemoryAthleteRepository repo;
    const uid = 'atleta_1';

    setUp(() {
      repo = InMemoryAthleteRepository();
    });

    test('calcula métricas biométricas correctamente desde baseline Nutri Qaly', () {
      final baseline = MedicalExam.defaultBaseline();
      expect(baseline.weightNum, 55.3);
      expect(baseline.heightMeters, 1.72);
      expect(baseline.fatKg, closeTo(4.86, 0.05));
      expect(baseline.muscleShort, '28.3 kg');
    });

    test('guarda y emite actualizaciones de ficha médica', () async {
      final baseline = MedicalExam.defaultBaseline();
      await repo.saveMedicalExam(uid, baseline.copyWith(weightKg: '58.0'));

      final current = await repo.getMedicalExamStream(uid).first;
      expect(current.weightKg, '58.0');
    });

    test('actualiza checklist diario de superávit nutricional', () async {
      const dateKey = '2026-11-29';
      await repo.toggleSurplusCheck(uid, dateKey, 'm1', true);
      final checks = await repo.getDailySurplusChecksStream(uid, dateKey).first;
      expect(checks['m1'], isTrue);
    });

    test('semilla de vóley y nutrición contiene las fases y comidas oficiales', () {
      expect(AthleteSeedData.prematchPhases.length, 4);
      expect(AthleteSeedData.studentMeals.length, 5);
      expect(AthleteSeedData.injuryRules.length, 3);
    });
  });
}
