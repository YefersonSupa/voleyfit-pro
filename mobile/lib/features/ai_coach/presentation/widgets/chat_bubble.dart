import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/ai_chat_message.dart';

/// Burbuja de chat enriquecida con soporte Markdown, fotos adjuntas, enlaces y tarjeta de actualización médica.
class AiChatBubble extends StatelessWidget {
  final AiChatMessage message;
  final VoidCallback? onApplyMedicalExam;

  const AiChatBubble({
    super.key,
    required this.message,
    this.onApplyMedicalExam,
  });

  Future<void> _launchLink(BuildContext context, String? href) async {
    if (href == null || href.trim().isEmpty) return;
    final uri = Uri.tryParse(href.trim());
    if (uri == null) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo abrir el enlace: $href')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isUser = message.isUser;
    final imgBytes = message.imageBytes;
    final exam = message.extractedMedicalExam;

    final bubbleColor = isUser
        ? theme.colorScheme.primary
        : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.75);

    final textColor = isUser
        ? Colors.white
        : theme.colorScheme.onSurface;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.86,
        ),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isUser ? 18 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 18),
          ),
          border: isUser
              ? null
              : Border.all(
                  color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
                ),
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isUser && message.providerUsed != null) ...[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.auto_awesome_rounded,
                    size: 13,
                    color: AppTheme.accentEmerald,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    message.providerUsed!,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
            ],
            if (imgBytes != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.memory(
                  imgBytes,
                  height: 170,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    height: 60,
                    color: Colors.black12,
                    alignment: Alignment.center,
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.image_not_supported_outlined, size: 18),
                        SizedBox(width: 6),
                        Text('Imagen adjunta', style: TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (isUser)
              Text(
                message.text,
                style: TextStyle(
                  color: textColor,
                  fontSize: 14.5,
                  height: 1.4,
                ),
              )
            else
              MarkdownBody(
                data: message.text,
                selectable: true,
                onTapLink: (text, href, title) => _launchLink(context, href),
                styleSheet: MarkdownStyleSheet(
                  p: TextStyle(
                    color: textColor,
                    fontSize: 14,
                    height: 1.45,
                  ),
                  h3: TextStyle(
                    color: textColor,
                    fontSize: 15.5,
                    fontWeight: FontWeight.bold,
                  ),
                  strong: TextStyle(
                    color: textColor,
                    fontWeight: FontWeight.bold,
                  ),
                  listBullet: TextStyle(color: textColor),
                  a: const TextStyle(
                    color: AppTheme.accentEmerald,
                    fontWeight: FontWeight.bold,
                    decoration: TextDecoration.underline,
                  ),
                  code: TextStyle(
                    color: theme.colorScheme.onSurfaceVariant,
                    backgroundColor:
                        theme.colorScheme.surface.withValues(alpha: 0.6),
                    fontSize: 12,
                  ),
                ),
              ),
            if (exam != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.accentEmerald.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppTheme.accentEmerald.withValues(alpha: 0.45),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.medical_information_rounded,
                          size: 16,
                          color: AppTheme.accentEmerald,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Examen Nutricional Extraído (${exam.date})',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Peso: ${exam.weightKg} kg · Grasa: ${exam.bodyFatPercent}% · Músculo: ${exam.muscleShort}\n'
                      'Brazo: ${exam.armCm} cm · Muslo: ${exam.thighCm} cm · Cintura: ${exam.waistCm} cm',
                      style: const TextStyle(fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: Key('apply_exam_btn_${message.id}'),
                        style: FilledButton.styleFrom(
                          backgroundColor: message.examApplied
                              ? Colors.grey.shade700
                              : AppTheme.accentEmerald,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                        ),
                        onPressed: message.examApplied ? null : onApplyMedicalExam,
                        icon: Icon(
                          message.examApplied
                              ? Icons.check_circle_rounded
                              : Icons.save_alt_rounded,
                          size: 16,
                        ),
                        label: Text(
                          message.examApplied
                              ? 'Ficha Médica Actualizada'
                              : 'Confirmar y Actualizar Ficha',
                          style: const TextStyle(fontSize: 12.5),
                        ),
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
