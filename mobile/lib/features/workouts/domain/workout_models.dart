import 'package:cloud_firestore/cloud_firestore.dart';

/// Alternativa de ejercicio (Plan B / Plan C) para adaptarse a disponibilidad de equipo.
class ExerciseAlternative {
  final String badge;
  final String condition;
  final String name;
  final String tech;
  final String bio;
  final String videoUrl;

  const ExerciseAlternative({
    required this.badge,
    required this.condition,
    required this.name,
    required this.tech,
    required this.bio,
    this.videoUrl = '',
  });
}

/// Elemento del protocolo de calentamiento específico antes de la sesión.
class WarmupItem {
  final String name;
  final String description;
  final String videoUrl;

  const WarmupItem({
    required this.name,
    required this.description,
    this.videoUrl = '',
  });
}

/// Ejercicio detallado dentro de una sesión diaria (Gym o Casa).
class ExerciseItem {
  final String id;
  final String number;
  final String name;
  final String sets;
  final String suggestedWeight;
  final String muscle;
  final String rest;
  final int repsMin;
  final int repsMax;
  final String technique;
  final List<String> biofeedback;
  final List<String> mistakes;
  final String videoUrl;
  final List<ExerciseAlternative> alternatives;
  final String voleyTransfer;

  const ExerciseItem({
    required this.id,
    required this.number,
    required this.name,
    required this.sets,
    required this.suggestedWeight,
    required this.muscle,
    required this.rest,
    this.repsMin = 8,
    this.repsMax = 12,
    required this.technique,
    this.biofeedback = const [],
    this.mistakes = const [],
    this.videoUrl = '',
    this.alternatives = const [],
    this.voleyTransfer = '',
  });
}

/// Sesión diaria de entrenamiento (Día 1 al 7).
class WorkoutDay {
  final int dayNumber;
  final String shortName;
  final String mode; // 'strength', 'voley', 'recovery', 'hypertrophy', 'morning'
  final String tag;
  final String title;
  final String description;
  final List<String> chips;
  final String progressionTag;
  final String progressionText;
  final List<WarmupItem> warmup;
  final List<ExerciseItem> exercises;

  const WorkoutDay({
    required this.dayNumber,
    required this.shortName,
    required this.mode,
    required this.tag,
    required this.title,
    required this.description,
    this.chips = const [],
    this.progressionTag = '',
    this.progressionText = '',
    this.warmup = const [],
    required this.exercises,
  });
}

/// Registro histórico de peso levantado en la Bitácora Pro.
class WeightLogEntry {
  final String? id;
  final String exId;
  final String exerciseName;
  final String weight;
  final String reps;
  final String notes;
  final String dateLabel;
  final DateTime createdAt;

  const WeightLogEntry({
    this.id,
    required this.exId,
    required this.exerciseName,
    required this.weight,
    required this.reps,
    this.notes = '',
    required this.dateLabel,
    required this.createdAt,
  });

  /// Extrae el valor numérico principal del peso para cálculo de Récords Personales (PR).
  double get numericWeight {
    final normalized = weight.replaceAll(',', '.');
    final match = RegExp(r'\d+(\.\d+)?').firstMatch(normalized);
    return match != null ? (double.tryParse(match.group(0)!) ?? 0.0) : 0.0;
  }

  /// Extrae el número de repeticiones logradas (ej. "4x12" -> 12, "10" -> 10).
  int get numericReps {
    final multMatch = RegExp(r'x\s*(\d+)', caseSensitive: false).firstMatch(reps);
    if (multMatch != null) {
      return int.tryParse(multMatch.group(1)!) ?? 0;
    }
    final match = RegExp(r'\d+').firstMatch(reps);
    return match != null ? (int.tryParse(match.group(0)!) ?? 0) : 0;
  }

  WeightLogEntry copyWith({
    String? id,
    String? exId,
    String? exerciseName,
    String? weight,
    String? reps,
    String? notes,
    String? dateLabel,
    DateTime? createdAt,
  }) {
    return WeightLogEntry(
      id: id ?? this.id,
      exId: exId ?? this.exId,
      exerciseName: exerciseName ?? this.exerciseName,
      weight: weight ?? this.weight,
      reps: reps ?? this.reps,
      notes: notes ?? this.notes,
      dateLabel: dateLabel ?? this.dateLabel,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toFirestoreMap() {
    return {
      'exId': exId,
      'exerciseName': exerciseName,
      'weight': weight,
      'reps': reps,
      'notes': notes,
      'dateLabel': dateLabel,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory WeightLogEntry.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final ts = data['createdAt'];
    DateTime parsedDate = DateTime.now();
    if (ts is Timestamp) {
      parsedDate = ts.toDate();
    } else if (ts is String) {
      parsedDate = DateTime.tryParse(ts) ?? DateTime.now();
    }

    return WeightLogEntry(
      id: doc.id,
      exId: data['exId'] as String? ?? '',
      exerciseName: data['exerciseName'] as String? ?? '',
      weight: data['weight'] as String? ?? '',
      reps: data['reps'] as String? ?? '',
      notes: data['notes'] as String? ?? '',
      dateLabel: data['dateLabel'] as String? ?? '',
      createdAt: parsedDate,
    );
  }
}
