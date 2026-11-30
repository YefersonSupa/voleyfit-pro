import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../domain/ai_chat_message.dart';
import '../../domain/ai_provider_config.dart';
import 'ai_provider_client.dart';

/// Adaptador REST para OpenAI (ChatGPT / GPT-4o / GPT-4o-mini).
class OpenAiProviderClient implements AiProviderClient {
  final http.Client _httpClient;

  OpenAiProviderClient({http.Client? httpClient})
      : _httpClient = httpClient ?? http.Client();

  @override
  Future<String> generateReply({
    required String prompt,
    Uint8List? imageBytes,
    required String systemContext,
    required List<AiChatMessage> history,
    required AiProviderSettings settings,
  }) async {
    final modelName = settings.modelName.trim().isEmpty
        ? AiProviderType.openAi.defaultModel
        : settings.modelName.trim();

    final messages = <Map<String, dynamic>>[
      {'role': 'system', 'content': systemContext},
    ];

    final recentHistory = history.length > 16
        ? history.sublist(history.length - 16)
        : history;

    for (final msg in recentHistory) {
      if (msg.text.trim().isEmpty) continue;
      messages.add({
        'role': msg.isUser ? 'user' : 'assistant',
        'content': msg.text,
      });
    }

    final effectivePrompt = prompt.trim().isNotEmpty
        ? prompt.trim()
        : 'Analiza esta imagen según las instrucciones de VoleyFit Pro.';

    if (imageBytes != null) {
      final b64 = base64Encode(imageBytes);
      messages.add({
        'role': 'user',
        'content': [
          {'type': 'text', 'text': effectivePrompt},
          {
            'type': 'image_url',
            'image_url': {'url': 'data:image/jpeg;base64,$b64'},
          },
        ],
      });
    } else {
      messages.add({
        'role': 'user',
        'content': effectivePrompt,
      });
    }

    final response = await _httpClient.post(
      Uri.parse('https://api.openai.com/v1/chat/completions'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${settings.apiKey.trim()}',
      },
      body: jsonEncode({
        'model': modelName,
        'messages': messages,
        'temperature': 0.5,
        'max_tokens': 1500,
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Error OpenAI (${response.statusCode}): ${_extractErrorMessage(response.body)}',
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = decoded['choices'] as List<dynamic>? ?? const [];
    if (choices.isEmpty) {
      throw Exception('OpenAI no devolvió opciones de respuesta.');
    }
    final first = choices.first as Map<String, dynamic>;
    final msg = first['message'] as Map<String, dynamic>?;
    final content = msg?['content'] as String? ?? '';
    if (content.trim().isEmpty) {
      throw Exception('OpenAI devolvió una respuesta vacía.');
    }
    return content.trim();
  }

  String _extractErrorMessage(String rawBody) {
    try {
      final map = jsonDecode(rawBody) as Map<String, dynamic>;
      final err = map['error'] as Map<String, dynamic>?;
      return err?['message'] as String? ?? rawBody;
    } catch (_) {
      return rawBody;
    }
  }
}
