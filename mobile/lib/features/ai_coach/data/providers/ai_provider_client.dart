import 'dart:typed_data';

import '../../domain/ai_chat_message.dart';
import '../../domain/ai_provider_config.dart';

/// Interfaz base para clientes de LLMs (Gemini, OpenAI, Claude).
abstract class AiProviderClient {
  Future<String> generateReply({
    required String prompt,
    Uint8List? imageBytes,
    required String systemContext,
    required List<AiChatMessage> history,
    required AiProviderSettings settings,
  });
}
