import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/config/app_config.dart';
import '../domain/athlete_models.dart';
import '../domain/athlete_repository.dart';

/// Implementación en Cloud Firestore para ficha médica y hábitos nutricionales diarios.
class FirestoreAthleteRepository implements AthleteRepository {
  final FirebaseFirestore _firestore;

  FirestoreAthleteRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _medicalDoc(String uid) {
    return _firestore
        .collection(AppConfig.firestoreRootCollection)
        .doc(uid)
        .collection('ficha_medica')
        .doc('actual');
  }

  DocumentReference<Map<String, dynamic>> _nutritionDoc(
    String uid,
    String dateKey,
  ) {
    return _firestore
        .collection(AppConfig.firestoreRootCollection)
        .doc(uid)
        .collection('nutricion_diaria')
        .doc(dateKey);
  }

  @override
  Stream<MedicalExam> getMedicalExamStream(String uid) {
    return _medicalDoc(uid).snapshots().map((snap) {
      final data = snap.data();
      if (data == null || data.isEmpty) {
        return MedicalExam.defaultBaseline();
      }
      return MedicalExam.fromMap(data);
    });
  }

  @override
  Future<void> saveMedicalExam(String uid, MedicalExam exam) async {
    await _medicalDoc(uid).set(exam.toMap(), SetOptions(merge: true));
  }

  @override
  Stream<Map<String, bool>> getDailySurplusChecksStream(
    String uid,
    String dateKey,
  ) {
    return _nutritionDoc(uid, dateKey).snapshots().map((snap) {
      final data = snap.data();
      if (data == null) return <String, bool>{};
      return data.map((k, v) => MapEntry(k, v == true));
    });
  }

  @override
  Future<void> toggleSurplusCheck(
    String uid,
    String dateKey,
    String itemKey,
    bool done,
  ) async {
    await _nutritionDoc(uid, dateKey).set(
      {itemKey: done},
      SetOptions(merge: true),
    );
  }
}
