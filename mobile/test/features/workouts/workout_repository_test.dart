import 'package:flutter_test/flutter_test.dart';
import 'package:voleyfit_mobile/features/workouts/data/in_memory_workout_repository.dart';
import 'package:voleyfit_mobile/features/workouts/data/voleyfit_seed_data.dart';
import 'package:voleyfit_mobile/features/workouts/domain/workout_models.dart';

void main() {
  group('Workout Models & VoleyFitSeedData Tests', () {
    test('contiene los 7 días completos de gimnasio y los 7 días en casa', () {
      expect(VoleyFitSeedData.gymDays.length, 7);
      expect(VoleyFitSeedData.homeDays.length, 7);
      expect(VoleyFitSeedData.gymDays.first.exercises.length, 6);
    });

    test('extrae correctamente peso numérico y repeticiones en formatos complejos', () {
      final log = WeightLogEntry(
        exId: 'd1-ex1',
        exerciseName: 'Press de Banca',
        weight: '32.5 kg (barra)',
        reps: '4x12',
        dateLabel: '29 nov 2026',
        createdAt: DateTime(2026, 11, 29),
      );
      expect(log.numericWeight, 32.5);
      expect(log.numericReps, 12);
    });
  });

  group('InMemoryWorkoutRepository Tests', () {
    late InMemoryWorkoutRepository repo;
    const uid = 'voleyfit_demo_atleta';

    setUp(() {
      repo = InMemoryWorkoutRepository();
    });

    test('carga marcas base de Nov 2026 por defecto', () async {
      final logs = await repo.getWeightLogsStream(uid).first;
      expect(logs.length, 8);
      expect(logs.any((l) => l.exId == 'd1-ex1'), isTrue);
    });

    test('permite crear, actualizar y eliminar registros en bitácora', () async {
      final newEntry = WeightLogEntry(
        exId: 'd1-ex3',
        exerciseName: 'Press Militar',
        weight: '10 kg c/manc',
        reps: '12',
        notes: 'Tope logrado',
        dateLabel: '29 nov 2026',
        createdAt: DateTime.now(),
      );

      await repo.saveWeightLog(uid, newEntry);
      var logs = await repo.getWeightLogsStream(uid).first;
      final saved = logs.first;
      expect(saved.weight, '10 kg c/manc');

      await repo.updateWeightLog(uid, saved.copyWith(weight: '12 kg c/manc'));
      logs = await repo.getWeightLogsStream(uid).first;
      expect(logs.first.weight, '12 kg c/manc');

      await repo.deleteWeightLog(uid, saved.id!);
      logs = await repo.getWeightLogsStream(uid).first;
      expect(logs.any((l) => l.id == saved.id), isFalse);
    });

    test('permite marcar y reiniciar checks diarios de ejercicios', () async {
      await repo.toggleExerciseCheck(uid, 'd1-ex1', true);
      var checks = await repo.getExerciseChecksStream(uid).first;
      expect(checks['d1-ex1'], isTrue);

      await repo.resetDayChecks(uid, ['d1-ex1']);
      checks = await repo.getExerciseChecksStream(uid).first;
      expect(checks['d1-ex1'], isFalse);
    });
  });
}
