import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../domain/workout_models.dart';
import '../../domain/workout_repository.dart';

/// Diálogo para registrar o editar pesos con cálculo de Doble Progresión y soporte offline.
class WeightLogDialog extends StatefulWidget {
  final String uid;
  final String exId;
  final String exerciseName;
  final int repsMin;
  final int repsMax;
  final WeightLogEntry? lastEntry;
  final WeightLogEntry? editingEntry;
  final WorkoutRepository workoutRepository;

  const WeightLogDialog({
    super.key,
    required this.uid,
    required this.exId,
    required this.exerciseName,
    this.repsMin = 8,
    this.repsMax = 12,
    this.lastEntry,
    this.editingEntry,
    required this.workoutRepository,
  });

  @override
  State<WeightLogDialog> createState() => _WeightLogDialogState();
}

class _WeightLogDialogState extends State<WeightLogDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _weightController;
  late final TextEditingController _repsController;
  late final TextEditingController _notesController;
  bool _isSaving = false;
  int _parsedReps = 0;

  @override
  void initState() {
    super.initState();
    final edit = widget.editingEntry;
    _nameController = TextEditingController(
      text: edit?.exerciseName ?? widget.exerciseName,
    );
    _weightController = TextEditingController(
      text: edit?.weight ?? widget.lastEntry?.weight ?? '',
    );
    _repsController = TextEditingController(text: edit?.reps ?? '');
    _notesController = TextEditingController(text: edit?.notes ?? '');
    _updateRepsFeedback(_repsController.text);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _weightController.dispose();
    _repsController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _updateRepsFeedback(String value) {
    final multMatch = RegExp(r'x\s*(\d+)', caseSensitive: false).firstMatch(value);
    int parsed = 0;
    if (multMatch != null) {
      parsed = int.tryParse(multMatch.group(1)!) ?? 0;
    } else {
      final m = RegExp(r'\d+').firstMatch(value);
      if (m != null) parsed = int.tryParse(m.group(0)!) ?? 0;
    }
    setState(() {
      _parsedReps = parsed;
    });
  }

  Widget? _buildProgressionFeedback() {
    if (_parsedReps <= 0) return null;
    if (_parsedReps >= widget.repsMax && widget.repsMax > 0) {
      return _feedbackBox(
        color: Colors.green,
        text:
            '🚀 ¡Tope alcanzado ($_parsedReps reps)! En tu próxima sesión sube +1 a +2 kg en mancuernas (+2.5 a +5 kg en máquina).',
      );
    }
    if (_parsedReps >= widget.repsMin) {
      return _feedbackBox(
        color: Colors.blue,
        text:
            '🔥 Buen rango hipertrófico ($_parsedReps reps). Mantén el peso y busca +1 repetición en la próxima sesión.',
      );
    }
    return _feedbackBox(
      color: Colors.amber.shade800,
      text:
          '⚖️ Peso exigente ($_parsedReps reps). Mantén este peso hasta dominar al menos ${widget.repsMin} reps limpias.',
    );
  }

  Widget _feedbackBox({required Color color, required String text}) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final isEditing = widget.editingEntry != null;
      final now = DateTime.now();
      final formattedDate = DateFormat('dd MMM yyyy', 'es').format(now);

      if (isEditing) {
        final updated = widget.editingEntry!.copyWith(
          exerciseName: _nameController.text.trim(),
          weight: _weightController.text.trim(),
          reps: _repsController.text.trim(),
          notes: _notesController.text.trim(),
        );
        try {
          await widget.workoutRepository
              .updateWeightLog(widget.uid, updated)
              .timeout(const Duration(seconds: 2));
        } on TimeoutException {
          _showOfflineSnackBar('Actualizado en modo offline. Se sincronizará automáticamente.');
        }
      } else {
        final entry = WeightLogEntry(
          exId: widget.exId,
          exerciseName: _nameController.text.trim(),
          weight: _weightController.text.trim(),
          reps: _repsController.text.trim(),
          notes: _notesController.text.trim(),
          dateLabel: formattedDate,
          createdAt: now,
        );
        try {
          await widget.workoutRepository
              .saveWeightLog(widget.uid, entry)
              .timeout(const Duration(seconds: 2));
        } on TimeoutException {
          _showOfflineSnackBar(
            'Guardado en modo offline. Se sincronizará automáticamente al recuperar señal.',
          );
        }
      }

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al guardar en bitácora: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  void _showOfflineSnackBar(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: Colors.amber.shade800,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.editingEntry != null;
    final theme = Theme.of(context);
    final feedback = _buildProgressionFeedback();

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    isEditing ? Icons.edit_note_rounded : Icons.fitness_center_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isEditing ? 'Editar Registro' : 'Registrar Marca',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameController,
                readOnly: widget.exId.isNotEmpty && !isEditing,
                decoration: const InputDecoration(
                  labelText: 'Ejercicio',
                  prefixIcon: Icon(Icons.sports_gymnastics_rounded),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Ingresa el ejercicio' : null,
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '🎯 Rango Objetivo: ${widget.repsMin} a ${widget.repsMax} reps (RIR 1-2)',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (widget.lastEntry != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        '⏮️ Último guardado: ${widget.lastEntry!.weight} (${widget.lastEntry!.reps} reps · ${widget.lastEntry!.dateLabel})',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      key: const Key('log_weight_field'),
                      controller: _weightController,
                      decoration: const InputDecoration(
                        labelText: 'Peso',
                        hintText: 'ej. 12 kg c/manc',
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      key: const Key('log_reps_field'),
                      controller: _repsController,
                      onChanged: _updateRepsFeedback,
                      decoration: const InputDecoration(
                        labelText: 'Reps logradas',
                        hintText: 'ej. 12 o 4x12',
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                    ),
                  ),
                ],
              ),
              ?feedback,
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: 'Notas / Sensaciones (RIR, técnica)',
                  hintText: 'ej. RIR 2, buena técnica',
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _isSaving ? null : () => Navigator.pop(context),
                    child: const Text('Cancelar'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    key: const Key('log_submit_btn'),
                    onPressed: _isSaving ? null : _save,
                    child: _isSaving
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(isEditing ? 'Actualizar' : 'Guardar'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
