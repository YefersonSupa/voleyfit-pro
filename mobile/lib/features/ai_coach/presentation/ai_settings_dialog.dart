import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_theme.dart';
import '../domain/ai_provider_config.dart';

/// Diálogo interactivo para enlazar cuenta de IA (Gemini, ChatGPT, Claude) y elegir modelo sin tocar código.
class AiSettingsDialog extends StatefulWidget {
  final String uid;
  final AiProviderSettings initialSettings;

  const AiSettingsDialog({
    super.key,
    required this.uid,
    required this.initialSettings,
  });

  @override
  State<AiSettingsDialog> createState() => _AiSettingsDialogState();
}

class _AiSettingsDialogState extends State<AiSettingsDialog> {
  late AiProviderType _selectedProvider;
  late TextEditingController _apiKeyCtrl;
  late TextEditingController _modelCtrl;
  late String _thinkingLevel;
  bool _obscureKey = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedProvider = widget.initialSettings.provider;
    _apiKeyCtrl = TextEditingController(text: widget.initialSettings.apiKey);
    _modelCtrl = TextEditingController(text: widget.initialSettings.modelName);
    _thinkingLevel = widget.initialSettings.thinkingLevel;
  }

  @override
  void dispose() {
    _apiKeyCtrl.dispose();
    _modelCtrl.dispose();
    super.dispose();
  }

  Future<void> _onProviderChanged(AiProviderType next) async {
    final savedKey = await AiProviderSettings.loadApiKeyForProvider(
      widget.uid,
      next,
    );
    final savedModel = await AiProviderSettings.loadModelForProvider(
      widget.uid,
      next,
    );
    if (!mounted) return;
    setState(() {
      _selectedProvider = next;
      _apiKeyCtrl.text = savedKey;
      _modelCtrl.text = savedModel;
    });
  }

  Future<void> _openConsole() async {
    final uri = Uri.parse(_selectedProvider.apiKeyConsoleUrl);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    final nextSettings = AiProviderSettings(
      provider: _selectedProvider,
      apiKey: _apiKeyCtrl.text.trim(),
      modelName: _modelCtrl.text.trim().isEmpty
          ? _selectedProvider.defaultModel
          : _modelCtrl.text.trim(),
      thinkingLevel: _thinkingLevel,
    );
    await AiProviderSettings.saveForUser(widget.uid, nextSettings);
    if (mounted) {
      Navigator.of(context).pop(nextSettings);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final models = _selectedProvider.recommendedModels;

    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.hub_rounded, color: AppTheme.accentEmerald),
          SizedBox(width: 8),
          Expanded(child: Text('Enlazar tu IA de Confianza')),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '1. Elige tu proveedor:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: AiProviderType.values.map((provider) {
                final selected = provider == _selectedProvider;
                return ChoiceChip(
                  label: Text(provider.shortName),
                  selected: selected,
                  onSelected: (_) => _onProviderChanged(provider),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _selectedProvider.keyGuideHint,
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 6),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: _openConsole,
                    icon: const Icon(Icons.open_in_new_rounded, size: 15),
                    label: Text(
                      'Obtener clave en ${_selectedProvider.displayName}',
                      style: const TextStyle(fontSize: 12.5),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('ai_api_key_input'),
              controller: _apiKeyCtrl,
              obscureText: _obscureKey,
              decoration: InputDecoration(
                labelText: 'API Key de ${_selectedProvider.shortName}',
                hintText: _selectedProvider == AiProviderType.gemini
                    ? 'AIzaSy...'
                    : 'sk-...',
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _obscureKey = !_obscureKey),
                  icon: Icon(
                    _obscureKey ? Icons.visibility : Icons.visibility_off,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              '2. Selecciona o escribe el modelo exacto:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: models.map((m) {
                final isSelected = _modelCtrl.text.trim() == m;
                return ActionChip(
                  label: Text(
                    m,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  backgroundColor: isSelected
                      ? AppTheme.accentEmerald.withValues(alpha: 0.2)
                      : null,
                  onPressed: () {
                    setState(() => _modelCtrl.text = m);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('ai_model_input'),
              controller: _modelCtrl,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Modelo activo (editable para nuevas versiones)',
                helperText: 'Ej. gemini-4-hydrogen, gemini-4-carbon, gemini-3.5-flash-lite, gpt-4o...',
              ),
            ),
            if (_selectedProvider == AiProviderType.gemini) ...[
              const SizedBox(height: 12),
              const Text(
                '3. Nivel de pensamiento:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: AiProviderSettings.allowedThinkingLevels(
                  _modelCtrl.text,
                ).map((lvl) {
                  final selected = _thinkingLevel == lvl;
                  return ChoiceChip(
                    label: Text(
                      lvl == 'auto' ? 'Predeterminado' : lvl,
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    selected: selected,
                    onSelected: (_) => setState(() => _thinkingLevel = lvl),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton.icon(
          key: const Key('save_ai_settings_btn'),
          onPressed: _isSaving ? null : _save,
          icon: const Icon(Icons.check_rounded, size: 18),
          label: const Text('Guardar Conexión'),
        ),
      ],
    );
  }
}
