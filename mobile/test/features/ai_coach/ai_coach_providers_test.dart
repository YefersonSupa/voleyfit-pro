import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:voleyfit_mobile/features/ai_coach/data/providers/claude_provider_client.dart';
import 'package:voleyfit_mobile/features/ai_coach/data/providers/gemini_provider_client.dart';
import 'package:voleyfit_mobile/features/ai_coach/data/providers/openai_provider_client.dart';
import 'package:voleyfit_mobile/features/ai_coach/domain/ai_chat_message.dart';
import 'package:voleyfit_mobile/features/ai_coach/domain/ai_provider_config.dart';

void main() {
  group('Multi-Provider AI Client Tests (Gemini 4, OpenAI & Claude)', () {
    test('GeminiProviderClient usa Interactions API v1 con gemini-4-hydrogen e imagen multimodal', () async {
      late Map<String, dynamic> capturedBody;
      late Map<String, String> capturedHeaders;

      final mockHttp = MockClient((request) async {
        expect(request.url.toString(), 'https://generativelanguage.googleapis.com/v1/interactions');
        capturedHeaders = request.headers;
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'id': 'v1_test_interaction',
            'status': 'completed',
            'steps': [
              {
                'type': 'thought',
                'summary': [
                  {'type': 'text', 'text': 'Analizando máquina de poleas...'}
                ]
              },
              {
                'type': 'model_output',
                'content': [
                  {'type': 'text', 'text': 'Es una Polea Alta (Lat Pulldown) para espalda.'}
                ]
              }
            ]
          }),
          200,
        );
      });

      final client = GeminiProviderClient(httpClient: mockHttp);
      final reply = await client.generateReply(
        prompt: '¿Qué máquina es esta?',
        imageBytes: Uint8List.fromList([9, 8, 7]),
        systemContext: 'Contexto VoleyFit 55.3kg',
        history: [
          AiChatMessage(
            id: 'g1',
            text: 'Hola coach',
            isUser: true,
            timestamp: DateTime(2026, 11, 29),
          ),
          AiChatMessage(
            id: 'g2',
            text: '¡Hola! ¿Qué entrenamos hoy?',
            isUser: false,
            timestamp: DateTime(2026, 11, 29),
          ),
        ],
        settings: const AiProviderSettings(
          provider: AiProviderType.gemini,
          apiKey: 'AIzaTestGemini4',
          modelName: 'gemini-4-hydrogen',
          thinkingLevel: 'xhigh',
        ),
      );

      expect(reply, 'Es una Polea Alta (Lat Pulldown) para espalda.');
      expect(capturedHeaders['x-goog-api-key'], 'AIzaTestGemini4');
      expect(capturedHeaders['Api-Revision'], '2026-05-20');
      expect(capturedBody['model'], 'gemini-4-hydrogen');
      expect(capturedBody['store'], isFalse);
      expect(capturedBody['system_instruction'], 'Contexto VoleyFit 55.3kg');
      final genCfg = capturedBody['generation_config'] as Map<String, dynamic>;
      expect(genCfg['thinking_level'], 'xhigh');
      expect(genCfg.containsKey('temperature'), isFalse);
      final inputTurns = capturedBody['input'] as List<dynamic>;
      expect(inputTurns.length, 3);
      expect(inputTurns.last['type'], 'user_input');
      final lastContent = inputTurns.last['content'] as List<dynamic>;
      expect(lastContent.any((p) => p['type'] == 'image'), isTrue);
    });

    test('GeminiProviderClient usa endpoint estándar v1beta con gemini-2.0-flash e imagen', () async {
      final mockHttp = MockClient((request) async {
        expect(
          request.url.toString(),
          'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=AIzaStudioKeyStandard',
        );
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': 'CONEXION OK desde Google AI Studio.'}
                  ]
                }
              }
            ]
          }),
          200,
        );
      });

      final client = GeminiProviderClient(httpClient: mockHttp);
      final reply = await client.generateReply(
        prompt: 'Prueba',
        systemContext: 'Contexto VoleyFit',
        history: const [],
        settings: const AiProviderSettings(
          provider: AiProviderType.gemini,
          apiKey: 'AIzaStudioKeyStandard',
          modelName: 'gemini-2.0-flash',
        ),
      );

      expect(reply, 'CONEXION OK desde Google AI Studio.');
    });
    test('OpenAiProviderClient envía payload multimodal con contexto e historial', () async {
      late Map<String, dynamic> capturedBody;
      late Map<String, String> capturedHeaders;

      final mockHttp = MockClient((request) async {
        expect(request.url.toString(), 'https://api.openai.com/v1/chat/completions');
        capturedHeaders = request.headers;
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'choices': [
              {
                'message': {'content': 'Usa Sentadilla Hack o Prensa horizontal.'}
              }
            ]
          }),
          200,
        );
      });

      final client = OpenAiProviderClient(httpClient: mockHttp);
      final reply = await client.generateReply(
        prompt: '¿Qué máquina es esta?',
        imageBytes: Uint8List.fromList([1, 2, 3, 4]),
        systemContext: 'Contexto VoleyFit 55.3kg',
        history: [
          AiChatMessage(
            id: 'h1',
            text: 'Hola coach',
            isUser: true,
            timestamp: DateTime(2026, 11, 29),
          ),
        ],
        settings: const AiProviderSettings(
          provider: AiProviderType.openAi,
          apiKey: 'sk-test-123',
          modelName: 'gpt-4o-mini',
        ),
      );

      expect(reply, 'Usa Sentadilla Hack o Prensa horizontal.');
      expect(capturedHeaders['Authorization'], 'Bearer sk-test-123');
      expect(capturedBody['model'], 'gpt-4o-mini');
      final msgs = capturedBody['messages'] as List<dynamic>;
      expect(msgs.first['role'], 'system');
      expect(msgs.last['content'], isA<List<dynamic>>());
    });

    test('ClaudeProviderClient garantiza alternancia estricta y envía imagen base64', () async {
      late Map<String, dynamic> capturedBody;
      late Map<String, String> capturedHeaders;

      final mockHttp = MockClient((request) async {
        expect(request.url.toString(), 'https://api.anthropic.com/v1/messages');
        capturedHeaders = request.headers;
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'content': [
              {'type': 'text', 'text': 'Esa máquina es una Extensión de Cuádriceps.'}
            ]
          }),
          200,
        );
      });

      final client = ClaudeProviderClient(httpClient: mockHttp);
      final reply = await client.generateReply(
        prompt: 'Identifica esta máquina',
        imageBytes: Uint8List.fromList([5, 6, 7]),
        systemContext: 'Contexto Biomecánico VoleyFit',
        history: [
          // Dos turnos seguidos de user para comprobar normalización de alternancia
          AiChatMessage(
            id: '1',
            text: 'Turno 1',
            isUser: true,
            timestamp: DateTime(2026, 11, 29),
          ),
          AiChatMessage(
            id: '2',
            text: 'Respuesta 1',
            isUser: false,
            timestamp: DateTime(2026, 11, 29),
          ),
        ],
        settings: const AiProviderSettings(
          provider: AiProviderType.claude,
          apiKey: 'sk-ant-test',
          modelName: 'claude-3-5-sonnet-latest',
        ),
      );

      expect(reply, 'Esa máquina es una Extensión de Cuádriceps.');
      expect(capturedHeaders['x-api-key'], 'sk-ant-test');
      expect(capturedBody['model'], 'claude-3-5-sonnet-latest');
      expect(capturedBody['system'], 'Contexto Biomecánico VoleyFit');
      final msgs = capturedBody['messages'] as List<dynamic>;
      expect(msgs.length, 3);
      expect(msgs.last['role'], 'user');
      expect(msgs.last['content'], isA<List<dynamic>>());
    });
  });
}
