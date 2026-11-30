import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../domain/ai_chat_message.dart';
import '../../domain/ai_provider_config.dart';
import 'ai_provider_client.dart';

/// Adaptador oficial para Google Gemini mediante la moderna Interactions API (`v1/interactions`),
/// compatible con Gemini 4 (`gemini-4-hydrogen`, `gemini-4-carbon`, `gemini-4-neon`, `gemini-4-argon`)
/// y Gemini 3.5 (`gemini-3.5-flash-lite`).
class GeminiProviderClient implements AiProviderClient {
  final http.Client _httpClient;

  GeminiProviderClient({http.Client? httpClient})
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
        ? AiProviderType.gemini.defaultModel
        : settings.modelName.trim();

    final turns = <Map<String, dynamic>>[];

    final recentHistory = history.length > 16
        ? history.sublist(history.length - 16)
        : history;

    for (final msg in recentHistory) {
      if (msg.text.trim().isEmpty) continue;
      turns.add({
        'type': msg.isUser ? 'user_input' : 'model_output',
        'content': [
          {'type': 'text', 'text': msg.text},
        ],
      });
    }

    final effectivePrompt = prompt.trim().isNotEmpty
        ? prompt.trim()
        : 'Analiza esta imagen según las instrucciones de VoleyFit Pro (identifica la máquina o extrae los resultados de mi examen nutricional).';

    final currentContent = <Map<String, dynamic>>[
      {'type': 'text', 'text': effectivePrompt},
    ];
    if (imageBytes != null) {
      currentContent.add({
        'type': 'image',
        'data': base64Encode(imageBytes),
        'mime_type': 'image/jpeg',
      });
    }

    turns.add({
      'type': 'user_input',
      'content': currentContent,
    });

    final generationConfig = <String, dynamic>{
      'max_output_tokens': 32768,
    };

    final allowedLevels = AiProviderSettings.allowedThinkingLevels(modelName);
    if (settings.thinkingLevel != 'auto' &&
        allowedLevels.contains(settings.thinkingLevel)) {
      generationConfig['thinking_level'] = settings.thinkingLevel;
    }

    final response = await _httpClient.post(
      Uri.parse('https://generativelanguage.googleapis.com/v1/interactions'),
      headers: {
        'Content-Type': 'application/json',
        'x-goog-api-key': settings.apiKey.trim(),
        'Api-Revision': '2026-05-20',
      },
      body: jsonEncode({
        'model': modelName,
        'store': false,
        'system_instruction': systemContext,
        'generation_config': generationConfig,
        'input': turns,
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Error Gemini (${response.statusCode}): ${_extractErrorMessage(response.body)}',
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final steps = decoded['steps'] as List<dynamic>? ?? const [];

    final buffer = StringBuffer();
    for (final step in steps.whereType<Map<String, dynamic>>()) {
      if (step['type'] == 'model_output') {
        final contents = step['content'] as List<dynamic>? ?? const [];
        for (final part in contents.whereType<Map<String, dynamic>>()) {
          if (part['type'] == 'text') {
            final t = part['text'] as String? ?? '';
            if (t.isNotEmpty) {
              if (buffer.isNotEmpty) buffer.writeln();
              buffer.write(t);
            }
          }
        }
      }
    }

    final outputText = buffer.toString().trim();
    if (outputText.isEmpty) {
      throw Exception('Gemini no devolvió texto en la respuesta ($modelName).');
    }
    return outputText;
  }

  String _extractErrorMessage(String rawBody) {
    try {
      final map = jsonDecode(rawBody) as Map<String, dynamic>;
      final err = map['error'];
      if (err is Map<String, dynamic>) {
        return err['message'] as String? ?? rawBody;
      }
      return rawBody;
    } catch (_) {
      return rawBody;
    }
  }
}
