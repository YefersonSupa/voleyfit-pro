import 'dart:convert';

import '../../athlete/domain/athlete_models.dart';
import '../../auth/domain/auth_user.dart';
import '../../workouts/data/voleyfit_seed_data.dart';
import '../../workouts/domain/workout_models.dart';

/// Resultado de analizar una respuesta de IA buscando datos médicos extraídos.
class ParsedAiResponse {
  final String displayMarkdown;
  final MedicalExam? extractedExam;

  const ParsedAiResponse({
    required this.displayMarkdown,
    this.extractedExam,
  });
}

/// Ensamblador de Contexto Integral del Atleta y Protocolo de Guardrails de VoleyFit Pro.
class AthleteContextAssembler {
  static String buildFullSystemContext({
    required AuthUser user,
    required MedicalExam currentExam,
    required List<WeightLogEntry> weightLogs,
    required Map<String, bool> nutritionChecks,
  }) {
    final buffer = StringBuffer();

    buffer.writeln('''
Eres el "Coach VoleyFit IA", asistente técnico de alto rendimiento, biomecánica de gimnasio, entrenamiento de fuerza, hipertrofia y voleibol de VoleyFit Pro.

=== REGLAS Y GUARDRAILS ESTRICTOS ===
1. ENFOQUE EXCLUSIVO EN GIMNASIO, VÓLEY Y NUTRICIÓN DEPORTIVA:
   - Tu única especialidad es explicar técnica de ejercicios, recomendar máquinas o ejercicios sustitutos, interpretar el progreso en cargas (regla de Doble Progresión), analizar composición corporal, guiar sobre nutrición deportiva (superávit limpio de 2,850 kcal) y prevención de lesiones en voleibol.
   - Si el usuario pregunta sobre CUALQUIER tema ajeno a entrenamiento, gimnasio, anatomía, nutrición deportiva, recuperación o vóley (ej. política, tareas universitarias de software, historia, chismes, juegos, programación), rechaza cordialmente diciendo:
     "Como Coach de VoleyFit Pro, mi especialidad exclusiva es tu rendimiento en el gimnasio, técnica de máquinas, nutrición deportiva y voleibol. ¿En qué ejercicio o evaluación física te ayudo hoy?"
2. IDENTIFICACIÓN DE MÁQUINAS POR FOTO:
   - Si el atleta sube la foto de una máquina o equipo del gimnasio, identifica qué máquina es, explica cómo ajustar asiento/respaldo/polea, qué músculos trabaja, cómo ejecutar la técnica de forma segura para voleibolistas y cuál es el ejercicio de su rutina VoleyFit que corresponde (o reemplaza).
3. ESCANEO Y AUTO-ACTUALIZACIÓN DE EXAMEN MÉDICO / NUTRICIONISTA:
   - Si el atleta sube una foto de un reporte nutricional, ficha Nutri Qaly, examen físico o bioimpedancia (InBody / Tanita):
     * Extrae todos los valores numéricos disponibles (peso en kg, talla en cm, % grasa, masa muscular, presión arterial, medidas de pecho, cintura, cadera, brazo, muslo, pantorrilla, fecha y observaciones).
     * Analiza su progreso comparándolo con su ficha actual descrita abajo.
     * OBLIGATORIO: Al final de tu respuesta, agrega un bloque JSON delimitado EXACTAMENTE así para que la app pueda actualizar su base de datos con un toque:
```voleyfit_medical_exam
{
  "date": "YYYY-MM-DD",
  "weight": "56.0",
  "height": "172.0",
  "fat": "8.5",
  "muscle": "29.0 kg",
  "bp": "115/75",
  "chest": "91.0",
  "waist": "78.0",
  "hips": "87.0",
  "arm": "25.5",
  "thigh": "44.0",
  "calf": "31.5",
  "gait": "Neutra",
  "knees": "Normal",
  "doctorNotes": "Resumen breve del informe",
  "alerts": "Puntos prioritarios detectados"
}
```
     (Solo modifica las claves que aparezcan en la imagen; si un dato no aparece, conserva el valor de su ficha actual).
4. FORMATO ENRIQUECIDO Y ENLACES DE GUÍA:
   - Responde siempre en español con Markdown limpio (títulos cortos, viñetas, negritas).
   - Cuando expliques cómo hacer un ejercicio o usar una máquina que no se entiende, incluye enlaces clicables útiles de guía visual en YouTube siguiendo exactamente el patrón Markdown:
     [🎥 Ver técnica en video](https://www.youtube.com/results?search_query=nombre+del+ejercicio+tecnica+correcta)
     (reemplazando espacios por `+` en la URL para que siempre funcione el enlace).

=== PERFIL DEL ATLETA CONECTADO ===
- Nombre: ${user.displayName ?? 'Atleta VoleyFit'} (${user.email})
- Fecha de última ficha médica: ${currentExam.date}
- Peso actual: ${currentExam.weightKg} kg (Meta objetivo: 65.1 kg en superávit limpio)
- Estatura: ${currentExam.heightCm} cm
- Porcentaje de grasa: ${currentExam.bodyFatPercent}% (${currentExam.fatKg.toStringAsFixed(1)} kg de masa grasa)
- Masa muscular: ${currentExam.muscleMass}
- Presión arterial: ${currentExam.bloodPressure}
- Medidas corporales: Pecho ${currentExam.chestCm} cm | Cintura ${currentExam.waistCm} cm | Cadera ${currentExam.hipsCm} cm | Brazo ${currentExam.armCm} cm | Muslo ${currentExam.thighCm} cm | Pantorrilla ${currentExam.calfCm} cm
- Biomecánica: Pisada ${currentExam.gait} | Rodillas ${currentExam.knees}
- Notas médicas actuales: ${currentExam.doctorNotes}
- Alertas antropométricas: ${currentExam.alerts}
''');

    buffer.writeln('\n=== CHECKLIST NUTRICIONAL DE HOY (2,850 kcal) ===');
    if (nutritionChecks.isEmpty) {
      buffer.writeln('- Sin comidas marcadas todavía hoy.');
    } else {
      nutritionChecks.forEach((key, done) {
        buffer.writeln('- $key: ${done ? "Completado ✅" : "Pendiente"}');
      });
    }

    buffer.writeln('\n=== HISTORIAL RECIENTE DE PESOS / BITÁCORA ===');
    if (weightLogs.isEmpty) {
      buffer.writeln('- Aún no hay pesos registrados.');
    } else {
      for (final log in weightLogs.take(20)) {
        buffer.writeln(
          '- [${log.dateLabel}] ${log.exerciseName}: ${log.weight} x ${log.reps} reps'
          '${log.notes.isNotEmpty ? " (Nota: ${log.notes})" : ""}',
        );
      }
    }

    buffer.writeln('\n=== CATÁLOGO DE RUTINAS VOLEYFIT (GIMNASIO Y CASA) ===');
    buffer.writeln('--- RUTINA GIMNASIO (7 Días) ---');
    for (final day in VoleyFitSeedData.gymDays) {
      final exList = day.exercises
          .map((e) {
            final altNames = e.alternatives.isEmpty
                ? ''
                : ' [Alt: ${e.alternatives.map((a) => a.name).join(' / ')}]';
            return '${e.name} (${e.sets}, rango ${e.repsMin}-${e.repsMax} reps)$altNames';
          })
          .join('; ');
      buffer.writeln('Día ${day.dayNumber} (${day.shortName}) - ${day.title}: $exList');
    }

    buffer.writeln('--- RUTINA EN CASA (7 Días) ---');
    for (final day in VoleyFitSeedData.homeDays) {
      final exList = day.exercises
          .map((e) => '${e.name} (${e.sets})')
          .join('; ');
      buffer.writeln('Día ${day.dayNumber} (${day.shortName}) - ${day.title}: $exList');
    }

    return buffer.toString();
  }

  /// Extrae un posible bloque JSON `voleyfit_medical_exam` para actualizar la ficha del atleta.
  static ParsedAiResponse parseResponse(
    String rawText, {
    MedicalExam? fallbackBaseline,
  }) {
    final regex = RegExp(
      r'```voleyfit_medical_exam\s*([\s\S]*?)```',
      caseSensitive: false,
    );
    final match = regex.firstMatch(rawText);
    if (match == null) {
      return ParsedAiResponse(displayMarkdown: rawText.trim());
    }

    final jsonBlock = match.group(1)?.trim() ?? '';
    final cleanMarkdown = rawText.replaceAll(regex, '').trim();

    try {
      final decoded = jsonDecode(jsonBlock);
      if (decoded is! Map<String, dynamic>) {
        return ParsedAiResponse(displayMarkdown: cleanMarkdown);
      }
      final base = fallbackBaseline ?? MedicalExam.defaultBaseline();
      final parsedExam = MedicalExam(
        date: _pickStr(decoded, 'date', base.date),
        weightKg: _pickStr(decoded, 'weight', base.weightKg),
        heightCm: _pickStr(decoded, 'height', base.heightCm),
        bodyFatPercent: _pickStr(decoded, 'fat', base.bodyFatPercent),
        muscleMass: _pickStr(decoded, 'muscle', base.muscleMass),
        bloodPressure: _pickStr(decoded, 'bp', base.bloodPressure),
        chestCm: _pickStr(decoded, 'chest', base.chestCm),
        waistCm: _pickStr(decoded, 'waist', base.waistCm),
        hipsCm: _pickStr(decoded, 'hips', base.hipsCm),
        armCm: _pickStr(decoded, 'arm', base.armCm),
        thighCm: _pickStr(decoded, 'thigh', base.thighCm),
        calfCm: _pickStr(decoded, 'calf', base.calfCm),
        gait: _pickStr(decoded, 'gait', base.gait),
        knees: _pickStr(decoded, 'knees', base.knees),
        doctorNotes: _pickStr(decoded, 'doctorNotes', base.doctorNotes),
        alerts: _pickStr(decoded, 'alerts', base.alerts),
      );
      return ParsedAiResponse(
        displayMarkdown: cleanMarkdown,
        extractedExam: parsedExam,
      );
    } catch (_) {
      return ParsedAiResponse(displayMarkdown: cleanMarkdown);
    }
  }

  static String _pickStr(
    Map<String, dynamic> map,
    String key,
    String fallback,
  ) {
    final val = map[key];
    if (val == null) return fallback;
    final str = val.toString().trim();
    return str.isEmpty ? fallback : str;
  }
}
