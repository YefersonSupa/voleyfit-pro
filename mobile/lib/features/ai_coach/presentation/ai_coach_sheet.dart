import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../athlete/domain/athlete_models.dart';
import '../../athlete/domain/athlete_repository.dart';
import '../../auth/domain/auth_user.dart';
import '../../workouts/domain/workout_models.dart';
import '../../workouts/domain/workout_repository.dart';
import '../domain/ai_chat_message.dart';
import '../domain/ai_coach_repository.dart';
import '../domain/ai_provider_config.dart';
import '../domain/athlete_context_assembler.dart';
import 'ai_settings_dialog.dart';
import 'widgets/chat_bubble.dart';

/// Hoja modal interactiva del Coach IA Universal (Multi-Proveedor, Multimodal y con Memoria Total).
class AiCoachSheet extends StatefulWidget {
  final AuthUser user;
  final AiCoachRepository aiCoachRepository;
  final AthleteRepository athleteRepository;
  final WorkoutRepository workoutRepository;

  const AiCoachSheet({
    super.key,
    required this.user,
    required this.aiCoachRepository,
    required this.athleteRepository,
    required this.workoutRepository,
  });

  static Future<void> show(
    BuildContext context, {
    required AuthUser user,
    required AiCoachRepository aiCoachRepository,
    required AthleteRepository athleteRepository,
    required WorkoutRepository workoutRepository,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.92,
        child: AiCoachSheet(
          user: user,
          aiCoachRepository: aiCoachRepository,
          athleteRepository: athleteRepository,
          workoutRepository: workoutRepository,
        ),
      ),
    );
  }

  @override
  State<AiCoachSheet> createState() => _AiCoachSheetState();
}

class _AiCoachSheetState extends State<AiCoachSheet> {
  final TextEditingController _promptCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final ImagePicker _picker = ImagePicker();

  AiProviderSettings _settings = const AiProviderSettings();
  Uint8List? _pendingImageBytes;
  bool _isSending = false;

  // Contexto vivo del atleta sincronizado en tiempo real
  MedicalExam _currentExam = MedicalExam.defaultBaseline();
  List<WeightLogEntry> _recentWeights = const [];
  Map<String, bool> _todayNutrition = const {};

  StreamSubscription<MedicalExam>? _examSub;
  StreamSubscription<List<WeightLogEntry>>? _weightsSub;
  StreamSubscription<Map<String, bool>>? _nutritionSub;

  String get _todayKey => DateFormat('yyyy-MM-dd').format(DateTime.now());

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _examSub = widget.athleteRepository
        .getMedicalExamStream(widget.user.uid)
        .listen((exam) => _currentExam = exam);
    _weightsSub = widget.workoutRepository
        .getWeightLogsStream(widget.user.uid)
        .listen((logs) => _recentWeights = logs);
    _nutritionSub = widget.athleteRepository
        .getDailySurplusChecksStream(widget.user.uid, _todayKey)
        .listen((checks) => _todayNutrition = checks);
  }

  @override
  void dispose() {
    _examSub?.cancel();
    _weightsSub?.cancel();
    _nutritionSub?.cancel();
    _promptCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    final loaded = await AiProviderSettings.loadForUser(widget.user.uid);
    if (mounted) {
      setState(() => _settings = loaded);
    }
  }

  Future<void> _openSettings() async {
    final updated = await showDialog<AiProviderSettings>(
      context: context,
      builder: (_) => AiSettingsDialog(
        uid: widget.user.uid,
        initialSettings: _settings,
      ),
    );
    if (updated != null && mounted) {
      setState(() => _settings = updated);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '✅ Conectado a ${updated.provider.shortName} (${updated.modelName})',
          ),
        ),
      );
    }
  }

  Future<void> _pickImage(ImageSource source, {String? prefillPrompt}) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 80,
      );
      if (picked != null && mounted) {
        final bytes = await picked.readAsBytes();
        setState(() {
          _pendingImageBytes = bytes;
          if (prefillPrompt != null && _promptCtrl.text.trim().isEmpty) {
            _promptCtrl.text = prefillPrompt;
          }
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo cargar la imagen: $e')),
        );
      }
    }
  }

  Future<void> _send(List<AiChatMessage> currentHistory, {String? overridePrompt}) async {
    final text = (overridePrompt ?? _promptCtrl.text).trim();
    final imageBytes = _pendingImageBytes;
    if ((text.isEmpty && imageBytes == null) || _isSending) return;

    setState(() {
      _isSending = true;
      if (overridePrompt == null) _promptCtrl.clear();
      _pendingImageBytes = null;
    });

    final fullContext = AthleteContextAssembler.buildFullSystemContext(
      user: widget.user,
      currentExam: _currentExam,
      weightLogs: _recentWeights,
      nutritionChecks: _todayNutrition,
    );

    try {
      await widget.aiCoachRepository.sendMessage(
        uid: widget.user.uid,
        prompt: text,
        imageBytes: imageBytes,
        fullSystemContext: fullContext,
        history: currentHistory,
        settings: _settings,
        currentExam: _currentExam,
      );
      _scrollToBottom();
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _applyExtractedExam(AiChatMessage message) async {
    final exam = message.extractedMedicalExam;
    if (exam == null) return;
    try {
      await widget.athleteRepository
          .saveMedicalExam(widget.user.uid, exam)
          .timeout(const Duration(seconds: 2), onTimeout: () {});
      await widget.aiCoachRepository.markExamApplied(widget.user.uid, message.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Ficha Médica actualizada automáticamente con tu examen.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar examen: $e')),
        );
      }
    }
  }

  Future<void> _confirmClearHistory() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Limpiar memoria del Coach'),
        content: const Text(
          'Se borrará el historial de conversaciones de este chat. Tu ficha médica y pesos levantados seguirán intactos.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Limpiar'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await widget.aiCoachRepository.clearHistory(widget.user.uid);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Column(
          children: [
            // Handle bar + Cabecera
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 10, 12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
                border: Border(
                  bottom: BorderSide(
                    color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
                  ),
                ),
              ),
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.accentEmerald.withValues(alpha: 0.18),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.auto_awesome_rounded,
                          color: AppTheme.accentEmerald,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Coach VoleyFit IA',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            GestureDetector(
                              onTap: _openSettings,
                              child: Row(
                                children: [
                                  Icon(
                                    _settings.hasValidKey
                                        ? Icons.check_circle_rounded
                                        : Icons.settings_suggest_rounded,
                                    size: 12,
                                    color: _settings.hasValidKey
                                        ? AppTheme.accentEmerald
                                        : AppTheme.warningAmber,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      '${_settings.provider.shortName} · ${_settings.modelName}',
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        key: const Key('ai_settings_btn'),
                        tooltip: 'Configurar IA y Modelo',
                        onPressed: _openSettings,
                        icon: const Icon(Icons.tune_rounded),
                      ),
                      IconButton(
                        key: const Key('ai_clear_history_btn'),
                        tooltip: 'Limpiar conversación',
                        onPressed: _confirmClearHistory,
                        icon: const Icon(Icons.delete_sweep_outlined),
                      ),
                      IconButton(
                        tooltip: 'Cerrar',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Lista de mensajes en tiempo real
            Expanded(
              child: StreamBuilder<List<AiChatMessage>>(
                stream: widget.aiCoachRepository.getChatHistoryStream(
                  widget.user.uid,
                ),
                builder: (context, snapshot) {
                  final messages = snapshot.data ?? const [];

                  if (messages.isEmpty) {
                    return _EmptyCoachWelcome(
                      settings: _settings,
                      onOpenSettings: _openSettings,
                      onQuickPrompt: (p) => _send(messages, overridePrompt: p),
                      onScanExam: () => _pickImage(
                        ImageSource.gallery,
                        prefillPrompt:
                            'Analiza esta evaluación nutricional y actualiza mi ficha médica.',
                      ),
                    );
                  }

                  return Column(
                    children: [
                      // Chips rápidos siempre accesibles arriba del chat
                      SizedBox(
                        height: 44,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          children: [
                            _QuickChip(
                              label: '📷 Escanear examen médico',
                              onTap: () => _pickImage(
                                ImageSource.gallery,
                                prefillPrompt:
                                    'Analiza mi evaluación nutricional y extrae mis nuevos valores.',
                              ),
                            ),
                            _QuickChip(
                              label: '🏋️ Sustituir Prensa 45°',
                              onTap: () => _send(
                                messages,
                                overridePrompt:
                                    'La máquina de Prensa a 45° está ocupada, ¿con qué ejercicio libre la reemplazo?',
                              ),
                            ),
                            _QuickChip(
                              label: '📈 Doble Progresión',
                              onTap: () => _send(
                                messages,
                                overridePrompt:
                                    'Según mis últimos pesos registrados, ¿en qué ejercicio debo subir peso?',
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: ListView.builder(
                          controller: _scrollCtrl,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          itemCount: messages.length,
                          itemBuilder: (context, index) {
                            final msg = messages[index];
                            return AiChatBubble(
                              message: msg,
                              onApplyMedicalExam: () => _applyExtractedExam(msg),
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),

            if (_isSending)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  children: [
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Analizando tu contexto y biomecánica...',
                      style: TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),

            // Previsualización de imagen adjunta
            if (_pendingImageBytes != null)
              Container(
                margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.memory(
                        _pendingImageBytes!,
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Imagen lista para enviar (máquina o examen médico)',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                    IconButton(
                      onPressed: () => setState(() => _pendingImageBytes = null),
                      icon: const Icon(Icons.close, size: 18),
                    ),
                  ],
                ),
              ),

            // Barra inferior de escritura y cámara
            StreamBuilder<List<AiChatMessage>>(
              stream: widget.aiCoachRepository.getChatHistoryStream(
                widget.user.uid,
              ),
              builder: (context, snapshot) {
                final history = snapshot.data ?? const [];
                return Container(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    border: Border(
                      top: BorderSide(
                        color: theme.colorScheme.outlineVariant
                            .withValues(alpha: 0.4),
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Tomar foto con cámara',
                        onPressed: _isSending
                            ? null
                            : () => _pickImage(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_rounded),
                      ),
                      IconButton(
                        tooltip: 'Adjuntar de galería',
                        onPressed: _isSending
                            ? null
                            : () => _pickImage(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_rounded),
                      ),
                      Expanded(
                        child: TextField(
                          key: const Key('ai_prompt_input'),
                          controller: _promptCtrl,
                          minLines: 1,
                          maxLines: 3,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _send(history),
                          decoration: const InputDecoration(
                            hintText: 'Consulta técnica, máquina o nutrición...',
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton.filled(
                        key: const Key('ai_send_btn'),
                        style: IconButton.styleFrom(
                          backgroundColor: AppTheme.accentEmerald,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _isSending ? null : () => _send(history),
                        icon: const Icon(Icons.send_rounded),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _QuickChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ActionChip(
        label: Text(label, style: const TextStyle(fontSize: 11.5)),
        visualDensity: VisualDensity.compact,
        onPressed: onTap,
      ),
    );
  }
}

class _EmptyCoachWelcome extends StatelessWidget {
  final AiProviderSettings settings;
  final VoidCallback onOpenSettings;
  final ValueChanged<String> onQuickPrompt;
  final VoidCallback onScanExam;

  const _EmptyCoachWelcome({
    required this.settings,
    required this.onOpenSettings,
    required this.onQuickPrompt,
    required this.onScanExam,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 12),
        const Icon(
          Icons.psychology_rounded,
          size: 56,
          color: AppTheme.accentEmerald,
        ),
        const SizedBox(height: 12),
        Text(
          'Tu Coach Biomecánico Personal',
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          'Tengo acceso a tus medidas (peso, grasa, brazo, muslo), tu bitácora de pesos y toda tu rutina de vóley.\n\n'
          'Puedes preguntarme por texto o enviarme fotos de máquinas del gym o tus exámenes de nutricionista.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.5,
            color: theme.colorScheme.onSurfaceVariant,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 18),
        if (!settings.hasValidKey)
          Card(
            color: AppTheme.warningAmber.withValues(alpha: 0.14),
            child: ListTile(
              leading: const Icon(
                Icons.key_rounded,
                color: AppTheme.warningAmber,
              ),
              title: const Text(
                'Conecta tu cuenta IA (Gratis con Gemini)',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
              ),
              subtitle: const Text(
                'Toca aquí para elegir Gemini, ChatGPT o Claude y vincular tu clave.',
                style: TextStyle(fontSize: 12),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: onOpenSettings,
            ),
          ),
        const SizedBox(height: 12),
        const Text(
          'Sugerencias para empezar:',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionChip(
              avatar: const Icon(Icons.document_scanner_rounded, size: 16),
              label: const Text('📷 Escanear hoja del nutricionista'),
              onPressed: onScanExam,
            ),
            ActionChip(
              label: const Text('🏋️ ¿Cómo sustituir la Prensa 45°?'),
              onPressed: () => onQuickPrompt(
                'La máquina de Prensa a 45° está ocupada, ¿con qué ejercicio libre la reemplazo?',
              ),
            ),
            ActionChip(
              label: const Text('📈 Analizar mis últimos pesos'),
              onPressed: () => onQuickPrompt(
                'Revisa mis últimos pesos levantados y dime dónde debo subir carga por Doble Progresión.',
              ),
            ),
            ActionChip(
              label: const Text('🏐 Cuidar rodillas al saltar'),
              onPressed: () => onQuickPrompt(
                '¿Cómo mejorar la técnica de aterrizaje para proteger mis rodillas en vóley?',
              ),
            ),
          ],
        ),
      ],
    );
  }
}
