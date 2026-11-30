import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/voleyfit_seed_data.dart';
import '../domain/workout_models.dart';
import '../domain/workout_repository.dart';
import 'widgets/exercise_card.dart';
import 'widgets/rest_timer_bar.dart';
import 'widgets/weight_log_dialog.dart';

/// Pantalla principal de entrenamiento: alterna entre Gimnasio (7 días) y En Casa (sin material).
class WorkoutsScreen extends StatefulWidget {
  final String uid;
  final WorkoutRepository workoutRepository;

  const WorkoutsScreen({
    super.key,
    required this.uid,
    required this.workoutRepository,
  });

  @override
  State<WorkoutsScreen> createState() => _WorkoutsScreenState();
}

class _WorkoutsScreenState extends State<WorkoutsScreen> {
  bool _isHomeMode = false;
  int _selectedDay = 1;

  List<WorkoutDay> get _activeDays =>
      _isHomeMode ? VoleyFitSeedData.homeDays : VoleyFitSeedData.gymDays;

  WorkoutDay get _currentDay => _activeDays.firstWhere(
    (d) => d.dayNumber == _selectedDay,
    orElse: () => _activeDays.first,
  );

  bool _matchesLog(WeightLogEntry log, ExerciseItem ex) {
    if (log.exId == ex.id) return true;
    if (log.exerciseName == ex.name) return true;
    final aliases = VoleyFitSeedData.exerciseAliases[ex.id] ?? const [];
    return aliases.contains(log.exerciseName);
  }

  Future<void> _toggleCheck(String exId, bool nextValue) async {
    try {
      await widget.workoutRepository
          .toggleExerciseCheck(widget.uid, exId, nextValue)
          .timeout(const Duration(seconds: 2));
    } on TimeoutException {
      // Guardado local offline en progreso
    } catch (_) {}
  }

  Future<void> _resetDay(List<String> exIds) async {
    try {
      await widget.workoutRepository
          .resetDayChecks(widget.uid, exIds)
          .timeout(const Duration(seconds: 2));
    } on TimeoutException {
      // Guardado local offline
    } catch (_) {}
  }

  Future<void> _openWeightDialog(ExerciseItem ex, WeightLogEntry? lastLog) async {
    await showDialog(
      context: context,
      builder: (_) => WeightLogDialog(
        uid: widget.uid,
        exId: ex.id,
        exerciseName: ex.name,
        repsMin: ex.repsMin,
        repsMax: ex.repsMax,
        lastEntry: lastLog,
        workoutRepository: widget.workoutRepository,
      ),
    );
  }

  Future<void> _openVideo(String url) async {
    if (url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final day = _currentDay;

    return StreamBuilder<Map<String, bool>>(
      stream: widget.workoutRepository.getExerciseChecksStream(widget.uid),
      initialData: const <String, bool>{},
      builder: (context, checkSnap) {
        final checks = checkSnap.data ?? const <String, bool>{};
        return StreamBuilder<List<WeightLogEntry>>(
          stream: widget.workoutRepository.getWeightLogsStream(widget.uid),
          initialData: const <WeightLogEntry>[],
          builder: (context, logsSnap) {
            final logs = logsSnap.data ?? const <WeightLogEntry>[];
            final completedCount = day.exercises
                .where((ex) => checks[ex.id] == true)
                .length;
            final totalCount = day.exercises.length;
            final progress =
                totalCount > 0 ? completedCount / totalCount : 0.0;

            return CustomScrollView(
              slivers: [
                // 1. Selector de Entorno (Gimnasio vs En Casa)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment<bool>(
                          value: false,
                          icon: Icon(Icons.fitness_center_rounded),
                          label: Text('Gimnasio (7 Días)'),
                        ),
                        ButtonSegment<bool>(
                          value: true,
                          icon: Icon(Icons.home_rounded),
                          label: Text('En Casa (Sin Material)'),
                        ),
                      ],
                      selected: {_isHomeMode},
                      onSelectionChanged: (selection) {
                        setState(() {
                          _isHomeMode = selection.first;
                        });
                      },
                    ),
                  ),
                ),

                // 2. Temporizador de Descanso
                const SliverToBoxAdapter(child: RestTimerBar()),

                // 3. Selector horizontal de los 7 días
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 68,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      itemCount: _activeDays.length,
                      itemBuilder: (context, index) {
                        final item = _activeDays[index];
                        final selected = item.dayNumber == _selectedDay;
                        final dotColor = item.dayNumber == 2 || item.dayNumber == 5
                            ? Colors.orange
                            : (item.dayNumber == 3 || item.dayNumber == 7
                                ? Colors.teal
                                : theme.colorScheme.primary);

                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: InkWell(
                            key: Key('day_btn_${item.dayNumber}'),
                            onTap: () => setState(() => _selectedDay = item.dayNumber),
                            borderRadius: BorderRadius.circular(14),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 58,
                              decoration: BoxDecoration(
                                color: selected
                                    ? theme.colorScheme.primary
                                    : theme.cardTheme.color,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: selected
                                      ? theme.colorScheme.primary
                                      : theme.dividerColor.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    item.shortName,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: selected
                                          ? Colors.white70
                                          : theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  Text(
                                    '0${item.dayNumber}',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: selected
                                          ? Colors.white
                                          : theme.colorScheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: selected ? Colors.white : dotColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),

                // 4. Tarjeta de Encabezado y Progreso de Sesión
                SliverToBoxAdapter(
                  child: Card(
                    margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              day.tag,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            day.title,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            day.description,
                            style: TextStyle(
                              fontSize: 13,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          if (day.chips.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: day.chips
                                  .map(
                                    (c) => Chip(
                                      label: Text(
                                        c,
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                      visualDensity: VisualDensity.compact,
                                      padding: EdgeInsets.zero,
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Progreso: $completedCount de $totalCount (${(progress * 100).round()}%)',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () => _resetDay(
                                  day.exercises.map((e) => e.id).toList(),
                                ),
                                icon: const Icon(Icons.refresh, size: 16),
                                label: const Text(
                                  'Reiniciar',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 8,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // 5. Banner de Progresión / Regla del Día
                if (day.progressionTag.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Container(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.secondary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: theme.colorScheme.secondary.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            day.progressionTag,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.secondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            day.progressionText,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),

                // 6. Calentamiento Colapsable
                if (day.warmup.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      child: ExpansionTile(
                        leading: const Icon(
                          Icons.local_fire_department_rounded,
                          color: Colors.orange,
                        ),
                        title: const Text(
                          'Calentamiento Específico',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          '${day.warmup.length} activaciones previas recomendadas',
                          style: const TextStyle(fontSize: 12),
                        ),
                        children: day.warmup.map((w) {
                          return ListTile(
                            dense: true,
                            title: Text(
                              w.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            subtitle: Text(
                              w.description,
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: w.videoUrl.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.play_circle_outline),
                                    onPressed: () => _openVideo(w.videoUrl),
                                  )
                                : null,
                          );
                        }).toList(),
                      ),
                    ),
                  ),

                // 7. Lista de Ejercicios
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final ex = day.exercises[index];
                      final isChecked = checks[ex.id] == true;
                      WeightLogEntry? lastLog;
                      for (final l in logs) {
                        if (_matchesLog(l, ex)) {
                          lastLog = l;
                          break;
                        }
                      }

                      return ExerciseCard(
                        exercise: ex,
                        isCompleted: isChecked,
                        lastLog: lastLog,
                        onToggleCompleted: () => _toggleCheck(ex.id, !isChecked),
                        onOpenWeightLog: () => _openWeightDialog(ex, lastLog),
                      );
                    },
                    childCount: day.exercises.length,
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 80)),
              ],
            );
          },
        );
      },
    );
  }
}
