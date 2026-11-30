import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/config/app_config.dart';
import '../domain/workout_models.dart';
import '../domain/workout_repository.dart';
import 'voleyfit_seed_data.dart';

/// Implementación Cloud Firestore con persistencia offline nativa y escritura atómica.
class FirestoreWorkoutRepository implements WorkoutRepository {
  final FirebaseFirestore _firestore;

  FirestoreWorkoutRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) {
    return _firestore.collection(AppConfig.firestoreRootCollection).doc(uid);
  }

  CollectionReference<Map<String, dynamic>> _logsCol(String uid) {
    return _userDoc(uid).collection('bitacora_pesos');
  }

  DocumentReference<Map<String, dynamic>> _checksDoc(String uid) {
    return _userDoc(uid).collection('estado_rutina').doc('checks');
  }

  @override
  Stream<List<WeightLogEntry>> getWeightLogsStream(String uid) {
    return _logsCol(uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(WeightLogEntry.fromDoc).toList());
  }

  @override
  Future<void> saveWeightLog(String uid, WeightLogEntry entry) async {
    final batch = _firestore.batch();
    batch.set(_userDoc(uid), {
      'uid': uid,
      'ultimaActividad': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final logDoc = _logsCol(uid).doc();
    batch.set(logDoc, entry.toFirestoreMap());
    await batch.commit();
  }

  @override
  Future<void> updateWeightLog(String uid, WeightLogEntry entry) async {
    if (entry.id == null || entry.id!.isEmpty) {
      throw ArgumentError('El registro debe tener un id válido para actualizar.');
    }
    await _logsCol(uid).doc(entry.id).update({
      'exerciseName': entry.exerciseName,
      'weight': entry.weight,
      'reps': entry.reps,
      'notes': entry.notes,
      'dateLabel': entry.dateLabel,
    });
  }

  @override
  Future<void> deleteWeightLog(String uid, String logId) async {
    await _logsCol(uid).doc(logId).delete();
  }

  @override
  Future<int> seedBaselineLogs(String uid) async {
    final existingSnap = await _logsCol(uid).limit(1).get();
    if (existingSnap.docs.isNotEmpty) {
      return 0;
    }

    final batch = _firestore.batch();
    batch.set(_userDoc(uid), {
      'uid': uid,
      'ultimaActividad': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final baselines = VoleyFitSeedData.baselineLogs;
    for (final entry in baselines) {
      batch.set(_logsCol(uid).doc(), entry.toFirestoreMap());
    }
    await batch.commit();
    return baselines.length;
  }

  @override
  Stream<Map<String, bool>> getExerciseChecksStream(String uid) {
    return _checksDoc(uid).snapshots().map((doc) {
      final data = doc.data();
      if (data == null) return <String, bool>{};
      return data.map((k, v) => MapEntry(k, v == true));
    });
  }

  @override
  Future<void> toggleExerciseCheck(
    String uid,
    String exId,
    bool completed,
  ) async {
    await _checksDoc(uid).set({exId: completed}, SetOptions(merge: true));
  }

  @override
  Future<void> resetDayChecks(String uid, List<String> exIds) async {
    if (exIds.isEmpty) return;
    final Map<String, dynamic> updates = {
      for (final id in exIds) id: false,
    };
    await _checksDoc(uid).set(updates, SetOptions(merge: true));
  }
}
