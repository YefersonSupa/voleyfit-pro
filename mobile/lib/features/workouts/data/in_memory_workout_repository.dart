import 'dart:async';

import '../domain/workout_models.dart';
import '../domain/workout_repository.dart';
import 'voleyfit_seed_data.dart';

/// Repositorio en memoria para pruebas unitarias y modo demo offline sin Firebase.
class InMemoryWorkoutRepository implements WorkoutRepository {
  final Map<String, List<WeightLogEntry>> _logsByUser = {};
  final Map<String, Map<String, bool>> _checksByUser = {};

  final _logsController = StreamController<List<WeightLogEntry>>.broadcast();
  final _checksController = StreamController<Map<String, bool>>.broadcast();
  int _counter = 1;

  InMemoryWorkoutRepository({bool seedDemo = true}) {
    if (seedDemo) {
      _logsByUser['voleyfit_demo_atleta'] = List.of(VoleyFitSeedData.baselineLogs);
    }
  }

  List<WeightLogEntry> _ensureLogs(String uid) {
    return _logsByUser.putIfAbsent(
      uid,
      () => List.of(VoleyFitSeedData.baselineLogs),
    );
  }

  Map<String, bool> _ensureChecks(String uid) {
    return _checksByUser.putIfAbsent(uid, () => <String, bool>{});
  }

  @override
  Stream<List<WeightLogEntry>> getWeightLogsStream(String uid) async* {
    yield List.unmodifiable(_ensureLogs(uid));
    yield* _logsController.stream;
  }

  @override
  Future<void> saveWeightLog(String uid, WeightLogEntry entry) async {
    final list = _ensureLogs(uid);
    final created = entry.copyWith(id: entry.id ?? 'log_${_counter++}');
    list.insert(0, created);
    _logsController.add(List.unmodifiable(list));
  }

  @override
  Future<void> updateWeightLog(String uid, WeightLogEntry entry) async {
    final list = _ensureLogs(uid);
    final idx = list.indexWhere((e) => e.id == entry.id);
    if (idx != -1) {
      list[idx] = entry;
      _logsController.add(List.unmodifiable(list));
    }
  }

  @override
  Future<void> deleteWeightLog(String uid, String logId) async {
    final list = _ensureLogs(uid);
    list.removeWhere((e) => e.id == logId);
    _logsController.add(List.unmodifiable(list));
  }

  @override
  Future<int> seedBaselineLogs(String uid) async {
    final list = _ensureLogs(uid);
    var added = 0;
    for (final base in VoleyFitSeedData.baselineLogs) {
      final exists = list.any((l) => l.exId == base.exId);
      if (!exists) {
        list.add(base.copyWith(id: 'base_${_counter++}'));
        added++;
      }
    }
    if (added > 0) {
      _logsController.add(List.unmodifiable(list));
    }
    return added;
  }

  @override
  Stream<Map<String, bool>> getExerciseChecksStream(String uid) async* {
    yield Map.unmodifiable(_ensureChecks(uid));
    yield* _checksController.stream;
  }

  @override
  Future<void> toggleExerciseCheck(
    String uid,
    String exId,
    bool completed,
  ) async {
    final map = _ensureChecks(uid);
    map[exId] = completed;
    _checksController.add(Map.unmodifiable(map));
  }

  @override
  Future<void> resetDayChecks(String uid, List<String> exIds) async {
    final map = _ensureChecks(uid);
    for (final id in exIds) {
      map[id] = false;
    }
    _checksController.add(Map.unmodifiable(map));
  }
}
