import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/config/app_config.dart';
import '../../athlete/domain/athlete_models.dart';
import '../domain/ai_chat_message.dart';
import '../domain/ai_coach_repository.dart';
import '../domain/ai_provider_config.dart';
import '../domain/athlete_context_assembler.dart';
import 'providers/ai_provider_client.dart';
import 'providers/claude_provider_client.dart';
import 'providers/gemini_provider_client.dart';
import 'providers/openai_provider_client.dart';

/// Repositorio central Multi-Proveedor con memoria conversacional persistente en Cloud Firestore.
class UniversalAiCoachRepository implements AiCoachRepository {
  final FirebaseFirestore _firestore;
  final Map<AiProviderType, AiProviderClient> _clients;

  UniversalAiCoachRepository({
    FirebaseFirestore? firestore,
    Map<AiProviderType, AiProviderClient>? clients,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _clients = clients ??
            {
              AiProviderType.gemini: GeminiProviderClient(),
              AiProviderType.openAi: OpenAiProviderClient(),
              AiProviderType.claude: ClaudeProviderClient(),
            };

  CollectionReference<Map<String, dynamic>> _chatCol(String uid) {
    return _firestore
        .collection(AppConfig.firestoreRootCollection)
        .doc(uid)
        .collection('chat_ia');
  }

  @override
  Stream<List<AiChatMessage>> getChatHistoryStream(String uid) {
    return _chatCol(uid)
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snap) => snap.docs.map(AiChatMessage.fromDoc).toList());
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
    final userDoc = _chatCol(uid).doc();
    final userMessage = AiChatMessage(
      id: userDoc.id,
      text: prompt.trim().isNotEmpty
          ? prompt.trim()
          : '📷 Foto adjunta para análisis técnico/médico',
      isUser: true,
      timestamp: DateTime.now(),
      imageBase64: imageBytes != null ? base64Encode(imageBytes) : null,
    );

    // Guardar en caché local / Firestore sin bloquear en modo offline
    await userDoc
        .set(userMessage.toFirestoreMap())
        .timeout(const Duration(seconds: 2), onTimeout: () {});

    if (!settings.hasValidKey) {
      final setupDoc = _chatCol(uid).doc();
      final setupMsg = AiChatMessage(
        id: setupDoc.id,
        text:
            '⚙️ **Conecta tu cuenta de IA para comenzar**\n\n'
            'Aún no has vinculado una API Key para **${settings.provider.displayName}**.\n\n'
            '1. Toca el ícono de **Ajustes (⚙️)** en la parte superior de este chat.\n'
            '2. Elige **Google Gemini** (¡es gratis con tu cuenta de Google o Google AI Pro!), **OpenAI (ChatGPT)** o **Claude**.\n'
            '3. Pega tu clave una sola vez y quedará guardada en tu cuenta para siempre.',
        isUser: false,
        timestamp: DateTime.now().add(const Duration(milliseconds: 50)),
        providerUsed: 'system-onboarding',
      );
      await setupDoc
          .set(setupMsg.toFirestoreMap())
          .timeout(const Duration(seconds: 2), onTimeout: () {});
      return setupMsg;
    }

    final client = _clients[settings.provider]!;
    String rawReply;
    try {
      rawReply = await client
          .generateReply(
            prompt: prompt,
            imageBytes: imageBytes,
            systemContext: fullSystemContext,
            history: history,
            settings: settings,
          )
          .timeout(const Duration(seconds: 45));
    } catch (e) {
      final errDoc = _chatCol(uid).doc();
      final errMsg = AiChatMessage(
        id: errDoc.id,
        text:
            '⚠️ **No pude conectar con ${settings.provider.shortName} (${settings.modelName})**\n\n'
            'Verifica tu conexión a internet o revisa tu clave API y modelo en ⚙️ **Ajustes de IA**.\n\n'
            'Detalle técnico: `$e`',
        isUser: false,
        timestamp: DateTime.now().add(const Duration(milliseconds: 50)),
        providerUsed: settings.modelName,
      );
      await errDoc
          .set(errMsg.toFirestoreMap())
          .timeout(const Duration(seconds: 2), onTimeout: () {});
      return errMsg;
    }

    final parsed = AthleteContextAssembler.parseResponse(
      rawReply,
      fallbackBaseline: currentExam,
    );

    final aiDoc = _chatCol(uid).doc();
    final aiMessage = AiChatMessage(
      id: aiDoc.id,
      text: parsed.displayMarkdown,
      isUser: false,
      timestamp: DateTime.now().add(const Duration(milliseconds: 100)),
      extractedMedicalExam: parsed.extractedExam,
      providerUsed: '${settings.provider.shortName} · ${settings.modelName}',
    );

    await aiDoc
        .set(aiMessage.toFirestoreMap())
        .timeout(const Duration(seconds: 2), onTimeout: () {});

    return aiMessage;
  }

  @override
  Future<void> markExamApplied(String uid, String messageId) async {
    await _chatCol(uid)
        .doc(messageId)
        .update({'examApplied': true})
        .timeout(const Duration(seconds: 2), onTimeout: () {});
  }

  @override
  Future<void> clearHistory(String uid) async {
    final snap = await _chatCol(uid).get().timeout(
          const Duration(seconds: 3),
          onTimeout: () => throw TimeoutException('Offline clear'),
        );
    final batch = _firestore.batch();
    for (final doc in snap.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit().timeout(const Duration(seconds: 2), onTimeout: () {});
  }
}
