import 'dart:typed_data';

import 'package:google_generative_ai/google_generative_ai.dart';

import '../../domain/ai_chat_message.dart';
import '../../domain/ai_provider_config.dart';
import 'ai_provider_client.dart';

/// Adaptador oficial para Google Gemini (1.5 Pro/Flash, 2.0 Flash, etc.).
class GeminiProviderClient implements AiProviderClient {
  @override
  Future<String> generateReply({
    required String prompt,
    Uint8List? imageBytes,
    required String systemContext,
    required List<AiChatMessage> history,
    required AiProviderSettings settings,
  }) async {
    final modelName = settings.modelName.trim().isEmpty
        ? AiProviderType.gemini.defaultModel
        : settings.modelName.trim();

    final model = GenerativeModel(
      model: modelName,
      apiKey: settings.apiKey.trim(),
      systemInstruction: Content.system(systemContext),
      generationConfig: GenerationConfig(
        temperature: 0.5,
        maxOutputTokens: 1500,
      ),
    );

    // Convertir últimas 16 interacciones a historial conversacional válido (alternando user/model)
    final recentHistory = history.length > 16
        ? history.sublist(history.length - 16)
        : history;

    final chatHistory = <Content>[];
    for (final msg in recentHistory) {
      if (msg.text.trim().isEmpty) continue;
      if (msg.isUser) {
        chatHistory.add(Content.text(msg.text));
      } else {
        chatHistory.add(Content.model([TextPart(msg.text)]));
      }
    }

    final chat = model.startChat(history: chatHistory);

    final parts = <Part>[];
    if (prompt.trim().isNotEmpty) {
      parts.add(TextPart(prompt.trim()));
    } else if (imageBytes != null) {
      parts.add(TextPart(
        'Analiza esta imagen según las instrucciones de VoleyFit Pro (identifica la máquina o extrae los resultados de mi examen nutricional).',
      ));
    }
    if (imageBytes != null) {
      parts.add(DataPart('image/jpeg', imageBytes));
    }

    final response = await chat.sendMessage(Content.multi(parts));
    final text = response.text;
    if (text == null || text.trim().isEmpty) {
      throw Exception('Gemini no devolvió una respuesta válida.');
    }
    return text.trim();
  }
}
