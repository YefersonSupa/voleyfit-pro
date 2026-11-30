import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../domain/ai_chat_message.dart';
import '../../domain/ai_provider_config.dart';
import 'ai_provider_client.dart';

/// Adaptador REST para Anthropic (Claude 3.5 Sonnet / Haiku).
class ClaudeProviderClient implements AiProviderClient {
  final http.Client _httpClient;

  ClaudeProviderClient({http.Client? httpClient})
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
        ? AiProviderType.claude.defaultModel
        : settings.modelName.trim();

    final messages = <Map<String, dynamic>>[];

    final recentHistory = history.length > 16
        ? history.sublist(history.length - 16)
        : history;

    for (final msg in recentHistory) {
      if (msg.text.trim().isEmpty) continue;
      final role = msg.isUser ? 'user' : 'assistant';
      // Anthropic exige alternancia estricta comenzando por 'user'
      if (messages.isEmpty && role != 'user') continue;
      if (messages.isNotEmpty && messages.last['role'] == role) {
        messages.last['content'] = '${messages.last['content']}\n${msg.text}';
      } else {
        messages.add({'role': role, 'content': msg.text});
      }
    }

    // Asegura que el último turno del historial no sea 'user' antes de agregar el nuevo mensaje 'user'
    if (messages.isNotEmpty && messages.last['role'] == 'user') {
      messages.removeLast();
    }

    final effectivePrompt = prompt.trim().isNotEmpty
        ? prompt.trim()
        : 'Analiza esta imagen según las instrucciones de VoleyFit Pro.';

    if (imageBytes != null) {
      final b64 = base64Encode(imageBytes);
      messages.add({
        'role': 'user',
        'content': [
          {
            'type': 'image',
            'source': {
              'type': 'base64',
              'media_type': 'image/jpeg',
              'data': b64,
            },
          },
          {'type': 'text', 'text': effectivePrompt},
        ],
      });
    } else {
      messages.add({
        'role': 'user',
        'content': effectivePrompt,
      });
    }

    final response = await _httpClient.post(
      Uri.parse('https://api.anthropic.com/v1/messages'),
      headers: {
        'Content-Type': 'application/json',
        'x-api-key': settings.apiKey.trim(),
        'anthropic-version': '2023-06-01',
      },
      body: jsonEncode({
        'model': modelName,
        'max_tokens': 1500,
        'system': systemContext,
        'messages': messages,
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Error Claude (${response.statusCode}): ${_extractErrorMessage(response.body)}',
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final contentBlocks = decoded['content'] as List<dynamic>? ?? const [];
    final textParts = contentBlocks
        .whereType<Map<String, dynamic>>()
        .where((b) => b['type'] == 'text')
        .map((b) => b['text'] as String? ?? '')
        .join('\n')
        .trim();

    if (textParts.isEmpty) {
      throw Exception('Claude no devolvió texto en la respuesta.');
    }
    return textParts;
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
