import 'dart:async';

import '../domain/athlete_models.dart';
import '../domain/athlete_repository.dart';

/// Repositorio en memoria para pruebas unitarias y modo offline demo.
class InMemoryAthleteRepository implements AthleteRepository {
  final Map<String, MedicalExam> _exams = {};
  final Map<String, Map<String, bool>> _nutrition = {};

  final _examController = StreamController<MedicalExam>.broadcast();
  final _nutritionController = StreamController<Map<String, bool>>.broadcast();

  @override
  Stream<MedicalExam> getMedicalExamStream(String uid) async* {
    yield _exams[uid] ?? MedicalExam.defaultBaseline();
    yield* _examController.stream;
  }

  @override
  Future<void> saveMedicalExam(String uid, MedicalExam exam) async {
    _exams[uid] = exam;
    _examController.add(exam);
  }

  @override
  Stream<Map<String, bool>> getDailySurplusChecksStream(
    String uid,
    String dateKey,
  ) async* {
    final key = '${uid}_$dateKey';
    yield Map.unmodifiable(_nutrition[key] ?? <String, bool>{});
    yield* _nutritionController.stream;
  }

  @override
  Future<void> toggleSurplusCheck(
    String uid,
    String dateKey,
    String itemKey,
    bool done,
  ) async {
    final key = '${uid}_$dateKey';
    final map = _nutrition.putIfAbsent(key, () => <String, bool>{});
    map[itemKey] = done;
    _nutritionController.add(Map.unmodifiable(map));
  }
}
