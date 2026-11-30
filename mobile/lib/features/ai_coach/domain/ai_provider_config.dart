import 'package:shared_preferences/shared_preferences.dart';

/// Proveedores de Inteligencia Artificial soportados por VoleyFit Pro.
enum AiProviderType {
  gemini,
  openAi,
  claude,
}

extension AiProviderTypeExtension on AiProviderType {
  String get displayName {
    switch (this) {
      case AiProviderType.gemini:
        return 'Google Gemini';
      case AiProviderType.openAi:
        return 'OpenAI (ChatGPT)';
      case AiProviderType.claude:
        return 'Anthropic (Claude)';
    }
  }

  String get shortName {
    switch (this) {
      case AiProviderType.gemini:
        return 'Gemini';
      case AiProviderType.openAi:
        return 'ChatGPT';
      case AiProviderType.claude:
        return 'Claude';
    }
  }

  String get defaultModel {
    switch (this) {
      case AiProviderType.gemini:
        return 'gemini-2.0-flash';
      case AiProviderType.openAi:
        return 'gpt-4o-mini';
      case AiProviderType.claude:
        return 'claude-3-5-haiku-latest';
    }
  }

  List<String> get recommendedModels {
    switch (this) {
      case AiProviderType.gemini:
        return const [
          'gemini-2.0-flash',
          'gemini-1.5-flash',
          'gemini-4-hydrogen',
          'gemini-3.5-flash-lite',
          'gemini-4-carbon',
          'gemini-4-neon',
          'gemini-4-argon',
        ];
      case AiProviderType.openAi:
        return const [
          'gpt-4o-mini',
          'gpt-4o',
          'o3-mini',
        ];
      case AiProviderType.claude:
        return const [
          'claude-3-5-haiku-latest',
          'claude-3-5-sonnet-latest',
        ];
    }
  }

  String get apiKeyConsoleUrl {
    switch (this) {
      case AiProviderType.gemini:
        return 'https://aistudio.google.com/app/apikey';
      case AiProviderType.openAi:
        return 'https://platform.openai.com/api-keys';
      case AiProviderType.claude:
        return 'https://console.anthropic.com/settings/keys';
    }
  }

  String get keyGuideHint {
    switch (this) {
      case AiProviderType.gemini:
        return 'Gratis con tu cuenta Google (o Google AI Pro) en Google AI Studio.';
      case AiProviderType.openAi:
        return 'Ingresa tu API Key (sk-...) desde OpenAI Platform.';
      case AiProviderType.claude:
        return 'Ingresa tu API Key (sk-ant-...) desde Anthropic Console.';
    }
  }
}

/// Configuración persistente de cuenta/modelo IA vinculada por cada atleta.
class AiProviderSettings {
  final AiProviderType provider;
  final String apiKey;
  final String modelName;
  final String thinkingLevel;

  const AiProviderSettings({
    this.provider = AiProviderType.gemini,
    this.apiKey = '',
    String? modelName,
    this.thinkingLevel = 'auto',
  }) : modelName = modelName ??
            (provider == AiProviderType.gemini
                ? 'gemini-4-hydrogen'
                : provider == AiProviderType.openAi
                    ? 'gpt-4o-mini'
                    : 'claude-3-5-haiku-latest');

  bool get hasValidKey => apiKey.trim().isNotEmpty;

  /// Niveles de pensamiento permitidos según la tabla oficial de modelos Gemini.
  static List<String> allowedThinkingLevels(String model) {
    final lower = model.trim().toLowerCase();
    if (lower.contains('flash-lite')) {
      return const ['auto', 'minimal', 'low', 'medium', 'high'];
    }
    if (lower.contains('carbon') || lower.contains('argon')) {
      return const ['auto', 'low', 'medium', 'high'];
    }
    return const ['auto', 'low', 'medium', 'high', 'xhigh'];
  }

  AiProviderSettings copyWith({
    AiProviderType? provider,
    String? apiKey,
    String? modelName,
    String? thinkingLevel,
  }) {
    final nextProvider = provider ?? this.provider;
    return AiProviderSettings(
      provider: nextProvider,
      apiKey: apiKey ?? this.apiKey,
      modelName: modelName ??
          (provider != null && provider != this.provider
              ? nextProvider.defaultModel
              : this.modelName),
      thinkingLevel: thinkingLevel ?? this.thinkingLevel,
    );
  }

  static Future<AiProviderSettings> loadForUser(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final providerName = prefs.getString('voleyfit_ai_provider_$uid');
    final provider = AiProviderType.values.firstWhere(
      (e) => e.name == providerName,
      orElse: () => AiProviderType.gemini,
    );
    final apiKey = prefs.getString('voleyfit_ai_key_${uid}_${provider.name}') ??
        const String.fromEnvironment('GEMINI_API_KEY', defaultValue: '');
    final modelName =
        prefs.getString('voleyfit_ai_model_${uid}_${provider.name}') ??
            provider.defaultModel;
    final thinkingLevel =
        prefs.getString('voleyfit_ai_thinking_${uid}_${provider.name}') ??
            'auto';

    return AiProviderSettings(
      provider: provider,
      apiKey: apiKey,
      modelName: modelName,
      thinkingLevel: thinkingLevel,
    );
  }

  static Future<void> saveForUser(String uid, AiProviderSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('voleyfit_ai_provider_$uid', settings.provider.name);
    await prefs.setString(
      'voleyfit_ai_key_${uid}_${settings.provider.name}',
      settings.apiKey.trim(),
    );
    await prefs.setString(
      'voleyfit_ai_model_${uid}_${settings.provider.name}',
      settings.modelName.trim().isEmpty
          ? settings.provider.defaultModel
          : settings.modelName.trim(),
    );
    await prefs.setString(
      'voleyfit_ai_thinking_${uid}_${settings.provider.name}',
      settings.thinkingLevel,
    );
  }

  static Future<String> loadApiKeyForProvider(
    String uid,
    AiProviderType provider,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('voleyfit_ai_key_${uid}_${provider.name}') ?? '';
  }

  static Future<String> loadModelForProvider(
    String uid,
    AiProviderType provider,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('voleyfit_ai_model_${uid}_${provider.name}') ??
        provider.defaultModel;
  }
}
