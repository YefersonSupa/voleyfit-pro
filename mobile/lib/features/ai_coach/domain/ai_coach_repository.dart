import 'dart:typed_data';

import '../../athlete/domain/athlete_models.dart';
import 'ai_chat_message.dart';
import 'ai_provider_config.dart';

/// Contrato agnóstico para interactuar con múltiples proveedores de IA y persistir memoria conversacional.
abstract class AiCoachRepository {
  Stream<List<AiChatMessage>> getChatHistoryStream(String uid);

  Future<AiChatMessage> sendMessage({
    required String uid,
    required String prompt,
    Uint8List? imageBytes,
    required String fullSystemContext,
    required List<AiChatMessage> history,
    required AiProviderSettings settings,
    required MedicalExam currentExam,
  });

  Future<void> markExamApplied(String uid, String messageId);

  Future<void> clearHistory(String uid);
}
