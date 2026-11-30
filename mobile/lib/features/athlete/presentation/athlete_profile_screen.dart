import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../auth/domain/auth_repository.dart';
import '../../auth/domain/auth_user.dart';
import '../domain/athlete_models.dart';
import '../domain/athlete_repository.dart';

/// Pantalla de Perfil del Atleta y Ficha Médica Antropométrica editable con soporte offline.
class AthleteProfileScreen extends StatefulWidget {
  final AuthUser user;
  final AuthRepository authRepository;
  final AthleteRepository athleteRepository;

  const AthleteProfileScreen({
    super.key,
    required this.user,
    required this.authRepository,
    required this.athleteRepository,
  });

  @override
  State<AthleteProfileScreen> createState() => _AthleteProfileScreenState();
}

class _AthleteProfileScreenState extends State<AthleteProfileScreen> {
  final ImagePicker _picker = ImagePicker();
  Uint8List? _avatarBytes;
  File? _localAvatarFile;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadSavedAvatar();
  }

  Future<void> _loadSavedAvatar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final base64String =
          prefs.getString('voleyfit_avatar_b64_${widget.user.uid}');
      if (base64String != null && mounted) {
        setState(() {
          _avatarBytes = base64Decode(base64String);
        });
        return;
      }
      final localPath =
          prefs.getString('voleyfit_avatar_path_${widget.user.uid}');
      if (localPath != null && mounted) {
        final file = File(localPath);
        if (file.existsSync()) {
          setState(() {
            _localAvatarFile = file;
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _pickAvatar() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 400,
        maxHeight: 400,
        imageQuality: 75,
      );
      if (picked != null && mounted) {
        final bytes = await picked.readAsBytes();
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          'voleyfit_avatar_b64_${widget.user.uid}',
          base64Encode(bytes),
        );
        await prefs.setString(
          'voleyfit_avatar_path_${widget.user.uid}',
          picked.path,
        );

        if (mounted) {
          setState(() {
            _avatarBytes = bytes;
            _localAvatarFile = File(picked.path);
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('✅ Foto de perfil guardada permanentemente.')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo cargar la imagen: $e')),
        );
      }
    }
  }

  Future<void> _openEditExamDialog(MedicalExam current) async {
    final weightCtrl = TextEditingController(text: current.weightKg);
    final fatCtrl = TextEditingController(text: current.bodyFatPercent);
    final muscleCtrl = TextEditingController(text: current.muscleMass);
    final armCtrl = TextEditingController(text: current.armCm);
    final thighCtrl = TextEditingController(text: current.thighCm);
    final notesCtrl = TextEditingController(text: current.doctorNotes);

    final updated = await showDialog<MedicalExam>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Actualizar Examen Físico'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: weightCtrl,
                decoration: const InputDecoration(labelText: 'Peso Corporal (kg)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: fatCtrl,
                decoration: const InputDecoration(labelText: 'Porcentaje de Grasa (%)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: muscleCtrl,
                decoration: const InputDecoration(labelText: 'Masa Muscular'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: armCtrl,
                      decoration: const InputDecoration(labelText: 'Brazo (cm)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: thighCtrl,
                      decoration: const InputDecoration(labelText: 'Muslo (cm)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notesCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Notas / Objetivos'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              final next = current.copyWith(
                date: DateTime.now().toIso8601String().split('T').first,
                weightKg: weightCtrl.text.trim(),
                bodyFatPercent: fatCtrl.text.trim(),
                muscleMass: muscleCtrl.text.trim(),
                armCm: armCtrl.text.trim(),
                thighCm: thighCtrl.text.trim(),
                doctorNotes: notesCtrl.text.trim(),
              );
              Navigator.pop(ctx, next);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    weightCtrl.dispose();
    fatCtrl.dispose();
    muscleCtrl.dispose();
    armCtrl.dispose();
    thighCtrl.dispose();
    notesCtrl.dispose();

    if (updated != null) {
      setState(() => _isSaving = true);
      try {
        await widget.athleteRepository
            .saveMedicalExam(widget.user.uid, updated)
            .timeout(const Duration(seconds: 2));
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('✅ Ficha médica actualizada en la nube.')),
          );
        }
      } on TimeoutException {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Guardado en modo offline. Se sincronizará automáticamente.'),
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return StreamBuilder<MedicalExam>(
      stream: widget.athleteRepository.getMedicalExamStream(widget.user.uid),
      initialData: MedicalExam.defaultBaseline(),
      builder: (context, snapshot) {
        final exam = snapshot.data ?? MedicalExam.defaultBaseline();

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
          children: [
            // Cabecera de perfil biométrico
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: _pickAvatar,
                      child: Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          CircleAvatar(
                            radius: 42,
                            backgroundColor:
                                theme.colorScheme.primary.withValues(alpha: 0.15),
                            backgroundImage: _avatarBytes != null
                                ? MemoryImage(_avatarBytes!)
                                : (_localAvatarFile != null
                                    ? FileImage(_localAvatarFile!)
                                    : (widget.user.photoUrl != null
                                        ? NetworkImage(widget.user.photoUrl!)
                                            as ImageProvider
                                        : null)),
                            child: _avatarBytes == null &&
                                    _localAvatarFile == null &&
                                    widget.user.photoUrl == null
                                ? Icon(
                                    Icons.person_rounded,
                                    size: 44,
                                    color: theme.colorScheme.primary,
                                  )
                                : null,
                          ),
                          CircleAvatar(
                            radius: 14,
                            backgroundColor: theme.colorScheme.primary,
                            child: const Icon(
                              Icons.camera_alt,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      widget.user.displayName ?? 'Atleta VoleyFit',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      widget.user.email,
                      style: TextStyle(
                        fontSize: 13,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _StatBox(
                          label: 'Peso',
                          value: '${exam.weightKg} kg',
                          color: theme.colorScheme.primary,
                        ),
                        _StatBox(
                          label: 'Grasa',
                          value: '${exam.bodyFatPercent}%',
                          color: Colors.amber.shade700,
                        ),
                        _StatBox(
                          label: 'Músculo',
                          value: exam.muscleShort,
                          color: theme.colorScheme.tertiary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Detalles de Examen Físico
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          '📋 Examen Físico & Medidas',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        FilledButton.tonalIcon(
                          onPressed:
                              _isSaving ? null : () => _openEditExamDialog(exam),
                          icon: const Icon(Icons.edit, size: 16),
                          label: const Text('Editar'),
                        ),
                      ],
                    ),
                    const Divider(),
                    _InfoRow('Fecha de evaluación', exam.date),
                    _InfoRow('Talla', '${exam.heightCm} cm (${exam.heightMeters.toStringAsFixed(2)} m)'),
                    _InfoRow('Presión arterial', exam.bloodPressure),
                    _InfoRow('Brazo / Muslo', '${exam.armCm} cm / ${exam.thighCm} cm'),
                    _InfoRow('Pecho / Cintura', '${exam.chestCm} cm / ${exam.waistCm} cm'),
                    _InfoRow('Pisada / Rodillas', '${exam.gait} / ${exam.knees}'),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Indicaciones: ${exam.doctorNotes}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '⚠️ ${exam.alerts}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.amber.shade800,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Cerrar Sesión
            OutlinedButton.icon(
              onPressed: () => widget.authRepository.signOut(),
              style: OutlinedButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
                side: BorderSide(color: theme.colorScheme.error),
              ),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Cerrar Sesión'),
            ),
          ],
        );
      },
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _StatBox({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(label, style: const TextStyle(fontSize: 11)),
            const SizedBox(height: 2),
            Text(
              value,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
