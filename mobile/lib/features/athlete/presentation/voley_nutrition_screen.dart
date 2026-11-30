import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/athlete_seed_data.dart';
import '../domain/athlete_repository.dart';

enum VoleyNutritionTab { voley, nutrition, glossary }

/// Pantalla combinada de Vóley Pre-Partido, Dieta de Mercado (2,850 kcal) y Glosario Técnico.
class VoleyNutritionScreen extends StatefulWidget {
  final String uid;
  final AthleteRepository athleteRepository;

  const VoleyNutritionScreen({
    super.key,
    required this.uid,
    required this.athleteRepository,
  });

  @override
  State<VoleyNutritionScreen> createState() => _VoleyNutritionScreenState();
}

class _VoleyNutritionScreenState extends State<VoleyNutritionScreen> {
  VoleyNutritionTab _currentTab = VoleyNutritionTab.voley;

  String get _todayKey => DateFormat('yyyy-MM-dd').format(DateTime.now());

  Future<void> _toggleSurplus(String itemKey, bool nextVal) async {
    try {
      await widget.athleteRepository
          .toggleSurplusCheck(widget.uid, _todayKey, itemKey, nextVal)
          .timeout(const Duration(seconds: 2));
    } on TimeoutException {
      // Guardado local offline
    }
  }

  Future<void> _openVideo(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: SegmentedButton<VoleyNutritionTab>(
            segments: const [
              ButtonSegment(
                value: VoleyNutritionTab.voley,
                icon: Icon(Icons.sports_volleyball_rounded),
                label: Text('Vóley'),
              ),
              ButtonSegment(
                value: VoleyNutritionTab.nutrition,
                icon: Icon(Icons.restaurant_menu_rounded),
                label: Text('Dieta'),
              ),
              ButtonSegment(
                value: VoleyNutritionTab.glossary,
                icon: Icon(Icons.menu_book_rounded),
                label: Text('Glosario'),
              ),
            ],
            selected: {_currentTab},
            onSelectionChanged: (sel) => setState(() => _currentTab = sel.first),
          ),
        ),
        Expanded(
          child: switch (_currentTab) {
            VoleyNutritionTab.voley => _buildVoleyView(theme),
            VoleyNutritionTab.nutrition => _buildNutritionView(theme),
            VoleyNutritionTab.glossary => _buildGlossaryView(theme),
          },
        ),
      ],
    );
  }

  Widget _buildVoleyView(ThemeData theme) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 80),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'BLINDAJE DE CANCHA · 12 MINUTOS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Calentamiento Oficial Pre-Partido',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Realiza esta secuencia antes de tus partidos de Viernes y Sábado para prevenir esguinces de tobillo, hombro del rematador y tendinitis rotuliana.',
                  style: TextStyle(fontSize: 13),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        for (final phase in AthleteSeedData.prematchPhases)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          phase.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      Chip(
                        label: Text(
                          phase.duration,
                          style: const TextStyle(fontSize: 11),
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                  if (phase.subtitle.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(phase.subtitle, style: const TextStyle(fontSize: 12)),
                  ],
                  const SizedBox(height: 6),
                  for (final step in phase.steps)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('• ', style: TextStyle(fontWeight: FontWeight.bold)),
                          Expanded(child: Text(step, style: const TextStyle(fontSize: 12))),
                        ],
                      ),
                    ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => _openVideo(phase.videoUrl),
                      icon: const Icon(Icons.play_circle_outline, size: 18),
                      label: const Text('Ver técnica en video'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 8),
        Text(
          'Reglas de Oro contra Lesiones en Partido',
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        for (final rule in AthleteSeedData.injuryRules)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text(
                rule.title,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(rule.content, style: const TextStyle(fontSize: 12)),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildNutritionView(ThemeData theme) {
    return StreamBuilder<Map<String, bool>>(
      stream: widget.athleteRepository.getDailySurplusChecksStream(
        widget.uid,
        _todayKey,
      ),
      initialData: const <String, bool>{},
      builder: (context, snap) {
        final checks = snap.data ?? const <String, bool>{};

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 80),
          children: [
            // Macros objetivo
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SUPERÁVIT ANABÓLICO · 2,850 KCAL',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.tertiary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Row(
                      children: [
                        _MacroTile(label: 'Calorías', value: '2,850', sub: '+350 kcal', color: Colors.orange),
                        _MacroTile(label: 'Proteína', value: '122 g', sub: '2.2 g/kg', color: Colors.green),
                        _MacroTile(label: 'Carbos', value: '395 g', sub: 'Glucógeno', color: Colors.amber),
                        _MacroTile(label: 'Grasas', value: '68 g', sub: 'Hormonas', color: Colors.purple),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Checklist diario de superávit
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '✅ Checklist Diario de Superávit (Hoy)',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 6),
                    for (final item in AthleteSeedData.surplusChecklistItems)
                      CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(item['label']!, style: const TextStyle(fontSize: 13)),
                        value: checks[item['key']] == true,
                        onChanged: (val) =>
                            _toggleSurplus(item['key']!, val == true),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Cronograma de 5 comidas
            for (final meal in AthleteSeedData.studentMeals)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              meal.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          Chip(
                            label: Text(meal.badge, style: const TextStyle(fontSize: 11)),
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      for (final food in meal.items)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Text('• $food', style: const TextStyle(fontSize: 12)),
                        ),
                      const SizedBox(height: 4),
                      Text(
                        meal.note,
                        style: TextStyle(
                          fontSize: 11,
                          fontStyle: FontStyle.italic,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Canasta semanal
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '🛒 Canasta Semanal Mercado Cusco (S/ 78 - 92)',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    for (final item in AthleteSeedData.weeklyMarketBasket)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text('• $item', style: const TextStyle(fontSize: 12)),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildGlossaryView(ThemeData theme) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 80),
      itemCount: AthleteSeedData.glossaryTerms.length,
      itemBuilder: (context, idx) {
        final item = AthleteSeedData.glossaryTerms[idx];
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ExpansionTile(
            title: Text(
              item.title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            subtitle: Text(item.subtitle, style: const TextStyle(fontSize: 12)),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Text(item.content, style: const TextStyle(fontSize: 13)),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MacroTile extends StatelessWidget {
  final String label;
  final String value;
  final String sub;
  final Color color;

  const _MacroTile({
    required this.label,
    required this.value,
    required this.sub,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border(bottom: BorderSide(color: color, width: 3)),
        ),
        child: Column(
          children: [
            Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
            Text(sub, style: TextStyle(fontSize: 10, color: color)),
          ],
        ),
      ),
    );
  }
}
