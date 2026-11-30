import 'athlete_models.dart';

/// Contrato para la persistencia de ficha médica y checklist nutricional diario.
abstract class AthleteRepository {
  Stream<MedicalExam> getMedicalExamStream(String uid);
  Future<void> saveMedicalExam(String uid, MedicalExam exam);

  Stream<Map<String, bool>> getDailySurplusChecksStream(
    String uid,
    String dateKey,
  );
  Future<void> toggleSurplusCheck(
    String uid,
    String dateKey,
    String itemKey,
    bool done,
  );
}
