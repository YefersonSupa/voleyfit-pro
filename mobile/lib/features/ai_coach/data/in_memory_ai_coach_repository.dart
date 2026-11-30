import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import '../../athlete/domain/athlete_models.dart';
import '../domain/ai_chat_message.dart';
import '../domain/ai_coach_repository.dart';
import '../domain/ai_provider_config.dart';

/// Repositorio en memoria para pruebas automatizadas y modo offline/demo de VoleyFit Pro.
class InMemoryAiCoachRepository implements AiCoachRepository {
  final Map<String, List<AiChatMessage>> _chats = {};
  final StreamController<String> _updates = StreamController<String>.broadcast();
  int _counter = 1;

  List<AiChatMessage> _getMessages(String uid) {
    return List<AiChatMessage>.unmodifiable(_chats[uid] ?? const []);
  }

  @override
  Stream<List<AiChatMessage>> getChatHistoryStream(String uid) async* {
    yield _getMessages(uid);
    await for (final updatedUid in _updates.stream) {
      if (updatedUid == uid) {
        yield _getMessages(uid);
      }
    }
  }

  @override
  Future<AiChatMessage> sendMessage({
    required String uid,
    required String prompt,
    Uint8List? imageBytes,
    required String fullSystemContext,
    required List<AiChatMessage> history,
    required AiProviderSettings settings,
    required MedicalExam currentExam,
  }) async {
    final list = _chats.putIfAbsent(uid, () => []);
    final userMsg = AiChatMessage(
      id: 'msg_${_counter++}',
      text: prompt.trim().isNotEmpty
          ? prompt.trim()
          : '📷 Foto adjunta para análisis',
      isUser: true,
      timestamp: DateTime.now(),
      imageBase64: imageBytes != null ? base64Encode(imageBytes) : null,
    );
    list.add(userMsg);
    _updates.add(uid);

    await Future.delayed(const Duration(milliseconds: 50));

    final lower = prompt.toLowerCase();
    String replyText;
    MedicalExam? extracted;

    if (imageBytes != null &&
        (lower.contains('nutri') ||
            lower.contains('examen') ||
            lower.contains('inbody') ||
            lower.contains('resultados'))) {
      replyText =
          '### 📋 Resultados del Examen Físico Detectados\n\n'
          'He analizado tu hoja de evaluación nutricional:\n'
          '- **Peso actualizado:** 56.2 kg *(+0.9 kg respecto a tu base de ${currentExam.weightKg} kg)*\n'
          '- **Grasa corporal:** 8.5%\n'
          '- **Masa muscular:** 29.1 kg\n'
          '- **Medidas:** Brazo 25.6 cm · Muslo 44.0 cm\n\n'
          'Presiona el botón de abajo para guardar estos datos directamente en tu Ficha Médica.';
      extracted = currentExam.copyWith(
        date: DateTime.now().toIso8601String().split('T').first,
        weightKg: '56.2',
        bodyFatPercent: '8.5',
        muscleMass: '29.1 kg',
        armCm: '25.6',
        thighCm: '44.0',
        doctorNotes: 'Actualizado mediante escaneo IA de evaluación nutricional.',
      );
    } else if (lower.contains('política') ||
        lower.contains('francia') ||
        lower.contains('programación')) {
      replyText =
          'Como Coach de VoleyFit Pro, mi especialidad exclusiva es tu rendimiento en el gimnasio, técnica de máquinas, nutrición deportiva y voleibol. ¿En qué ejercicio o evaluación física te ayudo hoy?';
    } else if (lower.contains('prensa') || lower.contains('máquina')) {
      replyText =
          '### 🏋️ Sustitución de Prensa a 45° para Vóley\n\n'
          'Si la máquina de **Prensa a 45°** está ocupada, te recomiendo hacer **Sentadilla Búlgara con Mancuernas** o **Sentadilla Hack**:\n'
          '- Mantén el torso ligeramente inclinado y baja controlando 3 segundos.\n'
          '- Sube explosivo simulando la fase de despegue de un remate.\n\n'
          '[🎥 Ver técnica de Sentadilla Búlgara](https://www.youtube.com/results?search_query=sentadilla+bulgara+tecnica+correcta)';
    } else {
      replyText =
          '### 🏐 Análisis Personalizado (${settings.provider.shortName})\n\n'
          'Con tu peso actual de **${currentExam.weightKg} kg** y tu objetivo de **65.1 kg**, concéntrate en alcanzar el tope de **12 repeticiones** en la regla de Doble Progresión antes de aumentar carga.\n\n'
          '¿Tienes dudas sobre alguna máquina específica o deseas adjuntar tu examen médico?';
    }

    final aiMsg = AiChatMessage(
      id: 'msg_${_counter++}',
      text: replyText,
      isUser: false,
      timestamp: DateTime.now(),
      extractedMedicalExam: extracted,
      providerUsed: '${settings.provider.shortName} · ${settings.modelName}',
    );
    list.add(aiMsg);
    _updates.add(uid);
    return aiMsg;
  }

  @override
  Future<void> markExamApplied(String uid, String messageId) async {
    final list = _chats[uid];
    if (list == null) return;
    final idx = list.indexWhere((m) => m.id == messageId);
    if (idx != -1) {
      list[idx] = list[idx].copyWith(examApplied: true);
      _updates.add(uid);
    }
  }

  @override
  Future<void> clearHistory(String uid) async {
    _chats[uid]?.clear();
    _updates.add(uid);
  }
}
