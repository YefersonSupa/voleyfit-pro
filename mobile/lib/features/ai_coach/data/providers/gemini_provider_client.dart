import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../domain/ai_chat_message.dart';
import '../../domain/ai_provider_config.dart';
import 'ai_provider_client.dart';

/// Adaptador dual para Google Gemini:
/// 1. Soporta la moderna Interactions API (`v1/interactions`) para modelos Gemini 4 (`gemini-4-*`).
/// 2. Soporta la API oficial universal de Google AI Studio (`v1beta/models/...:generateContent`),
///    con fallback automático transparente si la API Key no tiene acceso al endpoint /v1/interactions.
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
    final cleanApiKey = settings.apiKey.trim();
    if (cleanApiKey.isEmpty) {
      throw Exception('La API Key de Gemini está vacía.');
    }

    final modelName = settings.modelName.trim().isEmpty
        ? AiProviderType.gemini.defaultModel
        : settings.modelName.trim();

    // Si el modelo es explícitamente de la serie gemini-4 o 3.5, probamos primero Interactions API
    final isInteractionsModel =
        modelName.startsWith('gemini-4-') || modelName.startsWith('gemini-3.5-');

    if (isInteractionsModel) {
      try {
        return await _generateViaInteractions(
          modelName: modelName,
          prompt: prompt,
          imageBytes: imageBytes,
          systemContext: systemContext,
          history: history,
          settings: settings,
          apiKey: cleanApiKey,
        );
      } catch (interactionsError) {
        // Si el endpoint de interactions no está disponible en la cuenta (404/400/403),
        // realizamos fallback automático al endpoint universal generateContent
        final errStr = interactionsError.toString();
        final isEndpointOrModelNotFound =
            errStr.contains('404') || errStr.contains('400') || errStr.contains('Method not found');
        if (!isEndpointOrModelNotFound) {
          rethrow;
        }
      }
    }

    // Fallback o llamada directa al endpoint universal de Google AI Studio (v1beta)
    try {
      return await _generateViaGenerateContent(
        modelName: modelName,
        prompt: prompt,
        imageBytes: imageBytes,
        systemContext: systemContext,
        history: history,
        apiKey: cleanApiKey,
      );
    } catch (e) {
      final errStr = e.toString();
      // Si el modelo específico no existe en el tier del usuario (404), reintentamos con gemini-2.0-flash
      if (errStr.contains('404') && modelName != 'gemini-2.0-flash') {
        return await _generateViaGenerateContent(
          modelName: 'gemini-2.0-flash',
          prompt: prompt,
          imageBytes: imageBytes,
          systemContext: systemContext,
          history: history,
          apiKey: cleanApiKey,
        );
      }
      rethrow;
    }
  }

  Future<String> _generateViaInteractions({
    required String modelName,
    required String prompt,
    Uint8List? imageBytes,
    required String systemContext,
    required List<AiChatMessage> history,
    required AiProviderSettings settings,
    required String apiKey,
  }) async {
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
        'x-goog-api-key': apiKey,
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

  Future<String> _generateViaGenerateContent({
    required String modelName,
    required String prompt,
    Uint8List? imageBytes,
    required String systemContext,
    required List<AiChatMessage> history,
    required String apiKey,
  }) async {
    final url = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$modelName:generateContent?key=$apiKey',
    );

    final contents = <Map<String, dynamic>>[];

    final recentHistory = history.length > 16
        ? history.sublist(history.length - 16)
        : history;

    for (final msg in recentHistory) {
      if (msg.text.trim().isEmpty) continue;
      contents.add({
        'role': msg.isUser ? 'user' : 'model',
        'parts': [
          {'text': msg.text},
        ],
      });
    }

    final currentParts = <Map<String, dynamic>>[];
    if (prompt.trim().isNotEmpty) {
      currentParts.add({'text': prompt.trim()});
    }
    if (imageBytes != null) {
      currentParts.add({
        'inline_data': {
          'mime_type': 'image/jpeg',
          'data': base64Encode(imageBytes),
        },
      });
    }
    if (currentParts.isEmpty) {
      currentParts.add({'text': 'Analiza esta consulta o imagen para VoleyFit Pro.'});
    }

    contents.add({
      'role': 'user',
      'parts': currentParts,
    });

    final body = <String, dynamic>{
      'contents': contents,
    };

    if (systemContext.trim().isNotEmpty) {
      body['system_instruction'] = {
        'parts': [
          {'text': systemContext.trim()},
        ],
      };
    }

    final response = await _httpClient.post(
      url,
      headers: {
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Error Gemini (${response.statusCode}): ${_extractErrorMessage(response.body)}',
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List<dynamic>? ?? const [];
    if (candidates.isNotEmpty) {
      final first = candidates.first as Map<String, dynamic>;
      final content = first['content'] as Map<String, dynamic>?;
      final parts = content?['parts'] as List<dynamic>? ?? const [];
      final buffer = StringBuffer();
      for (final p in parts.whereType<Map<String, dynamic>>()) {
        final t = p['text'] as String? ?? '';
        if (t.isNotEmpty) buffer.write(t);
      }
      final out = buffer.toString().trim();
      if (out.isNotEmpty) return out;
    }

    throw Exception('Gemini no devolvió texto en la respuesta ($modelName).');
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
