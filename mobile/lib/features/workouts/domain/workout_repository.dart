import 'workout_models.dart';

/// Contrato abstracto para la gestión de bitácora de pesos y progreso de ejercicios.
abstract class WorkoutRepository {
  /// Stream reactivo del historial de pesos registrados ordenado del más reciente al más antiguo.
  Stream<List<WeightLogEntry>> getWeightLogsStream(String uid);

  /// Registra un nuevo levantamiento en la bitácora (soporte offline con caché local).
  Future<void> saveWeightLog(String uid, WeightLogEntry entry);

  /// Actualiza un registro existente.
  Future<void> updateWeightLog(String uid, WeightLogEntry entry);

  /// Elimina un registro de la bitácora.
  Future<void> deleteWeightLog(String uid, String logId);

  /// Precarga las marcas base de referencia si la bitácora del usuario está vacía.
  Future<int> seedBaselineLogs(String uid);

  /// Stream con el mapa de ejercicios completados (exId -> bool).
  Stream<Map<String, bool>> getExerciseChecksStream(String uid);

  /// Marca o desmarca un ejercicio como completado.
  Future<void> toggleExerciseCheck(String uid, String exId, bool completed);

  /// Reinicia los checks de una lista de ejercicios (por ejemplo, al empezar un nuevo ciclo semanal).
  Future<void> resetDayChecks(String uid, List<String> exIds);
}
