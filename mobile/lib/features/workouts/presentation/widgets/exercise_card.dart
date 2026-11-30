import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/workout_models.dart';

/// Tarjeta acordeón de ejercicio con check diario, último peso, técnica y variantes Plan B/C.
class ExerciseCard extends StatelessWidget {
  final ExerciseItem exercise;
  final bool isCompleted;
  final WeightLogEntry? lastLog;
  final VoidCallback onToggleCompleted;
  final VoidCallback onOpenWeightLog;

  const ExerciseCard({
    super.key,
    required this.exercise,
    required this.isCompleted,
    this.lastLog,
    required this.onToggleCompleted,
    required this.onOpenWeightLog,
  });

  Future<void> _openVideo(BuildContext context, String url) async {
    if (url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir el enlace de video.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isReadyToIncrease = lastLog != null &&
        exercise.repsMax > 5 &&
        lastLog!.numericReps >= exercise.repsMax;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isCompleted
              ? theme.colorScheme.tertiary.withValues(alpha: 0.7)
              : theme.dividerColor.withValues(alpha: 0.25),
          width: isCompleted ? 1.5 : 1,
        ),
      ),
      child: Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          leading: InkWell(
            onTap: onToggleCompleted,
            borderRadius: BorderRadius.circular(24),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isCompleted
                    ? theme.colorScheme.tertiary
                    : Colors.transparent,
                border: Border.all(
                  color: isCompleted
                      ? theme.colorScheme.tertiary
                      : theme.colorScheme.outline,
                  width: 2,
                ),
              ),
              child: isCompleted
                  ? const Icon(Icons.check, size: 18, color: Colors.white)
                  : Center(
                      child: Text(
                        exercise.number.replaceAll('#', ''),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
            ),
          ),
          title: Text(
            exercise.name,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              decoration: isCompleted ? TextDecoration.lineThrough : null,
              color: isCompleted
                  ? theme.colorScheme.onSurfaceVariant
                  : theme.colorScheme.onSurface,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                _MiniChip(
                  label: exercise.sets,
                  color: theme.colorScheme.primary,
                ),
                _MiniChip(
                  label: exercise.muscle,
                  color: Colors.indigo,
                ),
                if (lastLog != null)
                  _MiniChip(
                    label: '📌 Último: ${lastLog!.weight} × ${lastLog!.reps}',
                    color: Colors.teal,
                  ),
                if (isReadyToIncrease)
                  const _MiniChip(
                    label: '🚀 ¡Listo para subir!',
                    color: Colors.green,
                  ),
              ],
            ),
          ),
          children: [
            // Cuadrícula rápida de parámetros
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _ParamCell(label: 'Descanso', value: exercise.rest),
                  ),
                  Expanded(
                    child: _ParamCell(
                      label: 'Sugerido',
                      value: exercise.suggestedWeight,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Técnica
            _SectionBlock(
              title: '🎯 Técnica de Ejecución',
              content: exercise.technique,
              accentColor: theme.colorScheme.primary,
            ),

            if (exercise.biofeedback.isNotEmpty) ...[
              const SizedBox(height: 10),
              _BulletSection(
                title: '💡 ¿Cómo saber si lo haces bien?',
                items: exercise.biofeedback,
                color: Colors.green,
              ),
            ],

            if (exercise.mistakes.isNotEmpty) ...[
              const SizedBox(height: 10),
              _BulletSection(
                title: '⚠️ Errores a evitar',
                items: exercise.mistakes,
                color: Colors.redAccent,
              ),
            ],

            const SizedBox(height: 12),

            // Barra de acciones: Video + Anotar Peso
            Row(
              children: [
                if (exercise.videoUrl.isNotEmpty)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _openVideo(context, exercise.videoUrl),
                      icon: const Icon(Icons.play_circle_outline, size: 18),
                      label: const Text('Ver Video'),
                    ),
                  ),
                if (exercise.videoUrl.isNotEmpty) const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onOpenWeightLog,
                    icon: const Icon(Icons.edit_note_rounded, size: 18),
                    label: const Text('Anotar Peso'),
                  ),
                ),
              ],
            ),

            // Variantes Plan B y Plan C
            for (final alt in exercise.alternatives) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondary.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: theme.colorScheme.secondary.withValues(alpha: 0.25),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${alt.badge} ${alt.condition}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.secondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      alt.name,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(alt.tech, style: const TextStyle(fontSize: 12)),
                    if (alt.videoUrl.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () => _openVideo(context, alt.videoUrl),
                        icon: const Icon(Icons.play_arrow, size: 16),
                        label: const Text('Ver variante en video', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  ],
                ),
              ),
            ],

            if (exercise.voleyTransfer.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('🏐 ', style: TextStyle(fontSize: 14)),
                    Expanded(
                      child: Text(
                        exercise.voleyTransfer,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  final String label;
  final Color color;
  const _MiniChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _ParamCell extends StatelessWidget {
  final String label;
  final String value;
  const _ParamCell({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}

class _SectionBlock extends StatelessWidget {
  final String title;
  final String content;
  final Color accentColor;
  const _SectionBlock({
    required this.title,
    required this.content,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: accentColor,
          ),
        ),
        const SizedBox(height: 4),
        Text(content, style: const TextStyle(fontSize: 13, height: 1.4)),
      ],
    );
  }
}

class _BulletSection extends StatelessWidget {
  final String title;
  final List<String> items;
  final Color color;
  const _BulletSection({
    required this.title,
    required this.items,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text(item, style: const TextStyle(fontSize: 12)),
            ),
        ],
      ),
    );
  }
}
