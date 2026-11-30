import 'dart:async';
import 'package:flutter/material.dart';

import '../domain/workout_models.dart';
import '../domain/workout_repository.dart';
import 'widgets/weight_log_dialog.dart';

enum TrackerViewMode { summary, history }

/// Pantalla de Bitácora Pro: resumen por ejercicio con PRs y registro histórico cronológico.
class WeightTrackerScreen extends StatefulWidget {
  final String uid;
  final WorkoutRepository workoutRepository;

  const WeightTrackerScreen({
    super.key,
    required this.uid,
    required this.workoutRepository,
  });

  @override
  State<WeightTrackerScreen> createState() => _WeightTrackerScreenState();
}

class _WeightTrackerScreenState extends State<WeightTrackerScreen> {
  TrackerViewMode _viewMode = TrackerViewMode.summary;
  String _searchQuery = '';
  bool _isSeeding = false;

  Future<void> _seedBaselines() async {
    setState(() => _isSeeding = true);
    try {
      final count = await widget.workoutRepository
          .seedBaselineLogs(widget.uid)
          .timeout(const Duration(seconds: 3));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              count > 0
                  ? '✅ Se cargaron $count marcas base Nov 2026.'
                  : 'ℹ️ Ya tienes marcas registradas en tu Bitácora.',
            ),
          ),
        );
      }
    } on TimeoutException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Marcas base guardadas localmente. Se sincronizarán al conectar a internet.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSeeding = false);
    }
  }

  Future<void> _openCreateFreeLog() async {
    await showDialog(
      context: context,
      builder: (_) => WeightLogDialog(
        uid: widget.uid,
        exId: '',
        exerciseName: '',
        workoutRepository: widget.workoutRepository,
      ),
    );
  }

  Future<void> _openEditLog(WeightLogEntry entry) async {
    await showDialog(
      context: context,
      builder: (_) => WeightLogDialog(
        uid: widget.uid,
        exId: entry.exId,
        exerciseName: entry.exerciseName,
        editingEntry: entry,
        workoutRepository: widget.workoutRepository,
      ),
    );
  }

  Future<void> _deleteLog(WeightLogEntry entry) async {
    if (entry.id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar Registro'),
        content: Text(
          '¿Seguro que deseas eliminar "${entry.exerciseName} (${entry.weight})"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        await widget.workoutRepository
            .deleteWeightLog(widget.uid, entry.id!)
            .timeout(const Duration(seconds: 2));
      } on TimeoutException {
        // Eliminación en caché local offline
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return StreamBuilder<List<WeightLogEntry>>(
      stream: widget.workoutRepository.getWeightLogsStream(widget.uid),
      builder: (context, snapshot) {
        final logs = snapshot.data ?? const <WeightLogEntry>[];
        final filtered = logs.where((l) {
          if (_searchQuery.isEmpty) return true;
          final q = _searchQuery.toLowerCase();
          return l.exerciseName.toLowerCase().contains(q) ||
              l.notes.toLowerCase().contains(q);
        }).toList();

        return Column(
          children: [
            // Cabecera y acciones rápidas
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: SegmentedButton<TrackerViewMode>(
                          segments: const [
                            ButtonSegment(
                              value: TrackerViewMode.summary,
                              icon: Icon(Icons.emoji_events_outlined),
                              label: Text('Resumen & PRs'),
                            ),
                            ButtonSegment(
                              value: TrackerViewMode.history,
                              icon: Icon(Icons.history_rounded),
                              label: Text('Historial'),
                            ),
                          ],
                          selected: {_viewMode},
                          onSelectionChanged: (sel) =>
                              setState(() => _viewMode = sel.first),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        tooltip: 'Nuevo registro libre',
                        onPressed: _openCreateFreeLog,
                        icon: const Icon(Icons.add),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    decoration: const InputDecoration(
                      hintText: 'Buscar ejercicio o nota (ej. Banca, Prensa)...',
                      prefixIcon: Icon(Icons.search),
                      isDense: true,
                    ),
                    onChanged: (val) => setState(() => _searchQuery = val.trim()),
                  ),
                  if (logs.isEmpty) ...[
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _isSeeding ? null : _seedBaselines,
                      icon: const Icon(Icons.download_rounded),
                      label: const Text('Cargar Marcas Base (Nov 2026)'),
                    ),
                  ],
                ],
              ),
            ),

            // Contenido de la bitácora
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          logs.isEmpty
                              ? 'Aún no hay pesos registrados.\nToca "Anotar Peso" en cualquier ejercicio o carga tus marcas base.'
                              : 'No se encontraron registros para "$_searchQuery".',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    )
                  : _viewMode == TrackerViewMode.summary
                      ? _buildSummaryView(filtered, theme)
                      : _buildHistoryView(filtered, theme),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSummaryView(List<WeightLogEntry> logs, ThemeData theme) {
    final Map<String, List<WeightLogEntry>> grouped = {};
    final List<String> order = [];
    for (final l in logs) {
      final key = l.exId.isNotEmpty ? l.exId : l.exerciseName;
      if (!grouped.containsKey(key)) {
        grouped[key] = [];
        order.add(key);
      }
      grouped[key]!.add(l);
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 80),
      itemCount: order.length,
      itemBuilder: (context, idx) {
        final list = grouped[order[idx]]!;
        final latest = list.first;
        WeightLogEntry prEntry = latest;
        for (final item in list) {
          if (item.numericWeight >= prEntry.numericWeight) {
            prEntry = item;
          }
        }

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        latest.exerciseName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.tertiary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${latest.weight} · ${latest.reps} reps',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: theme.colorScheme.tertiary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  children: [
                    Text(
                      'Último: ${latest.dateLabel}',
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      '${list.length} ${list.length == 1 ? 'registro' : 'registros'}',
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      '🏆 PR: ${prEntry.weight} × ${prEntry.reps}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.amber.shade700,
                      ),
                    ),
                  ],
                ),
                if (latest.notes.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    latest.notes,
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      onPressed: () => _openEditLog(latest),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                      onPressed: () => _deleteLog(latest),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHistoryView(List<WeightLogEntry> logs, ThemeData theme) {
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 80),
      itemCount: logs.length,
      itemBuilder: (context, idx) {
        final item = logs[idx];
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
          child: ListTile(
            title: Text(
              item.exerciseName,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${item.weight} · ${item.reps} reps — ${item.dateLabel}'),
                if (item.notes.isNotEmpty)
                  Text(
                    item.notes,
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.colorScheme.primary,
                    ),
                  ),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  onPressed: () => _openEditLog(item),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                  onPressed: () => _deleteLog(item),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
