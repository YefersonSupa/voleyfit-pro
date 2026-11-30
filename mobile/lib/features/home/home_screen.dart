import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../ai_coach/domain/ai_coach_repository.dart';
import '../ai_coach/presentation/ai_coach_sheet.dart';
import '../athlete/domain/athlete_repository.dart';
import '../athlete/presentation/athlete_profile_screen.dart';
import '../athlete/presentation/voley_nutrition_screen.dart';
import '../auth/domain/auth_repository.dart';
import '../auth/domain/auth_user.dart';
import '../workouts/domain/workout_repository.dart';
import '../workouts/presentation/weight_tracker_screen.dart';
import '../workouts/presentation/workouts_screen.dart';

/// Contenedor de inyección de dependencias en el árbol de widgets.
class RepositoryProvider extends InheritedWidget {
  final AuthRepository authRepository;
  final WorkoutRepository workoutRepository;
  final AthleteRepository athleteRepository;
  final AiCoachRepository aiCoachRepository;

  const RepositoryProvider({
    super.key,
    required this.authRepository,
    required this.workoutRepository,
    required this.athleteRepository,
    required this.aiCoachRepository,
    required super.child,
  });

  static RepositoryProvider of(BuildContext context) {
    final result =
        context.dependOnInheritedWidgetOfExactType<RepositoryProvider>();
    assert(result != null, 'No se encontró RepositoryProvider en el contexto.');
    return result!;
  }

  @override
  bool updateShouldNotify(RepositoryProvider oldWidget) {
    return authRepository != oldWidget.authRepository ||
        workoutRepository != oldWidget.workoutRepository ||
        athleteRepository != oldWidget.athleteRepository ||
        aiCoachRepository != oldWidget.aiCoachRepository;
  }
}

/// Pantalla principal con navegación Material 3 de 4 módulos.
class HomeScreen extends StatefulWidget {
  final AuthUser user;
  final ThemeMode currentThemeMode;
  final VoidCallback onToggleTheme;

  const HomeScreen({
    super.key,
    required this.user,
    required this.currentThemeMode,
    required this.onToggleTheme,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final repos = RepositoryProvider.of(context);
    final isDark = widget.currentThemeMode == ThemeMode.dark;

    final List<Widget> pages = [
      WorkoutsScreen(
        uid: widget.user.uid,
        workoutRepository: repos.workoutRepository,
      ),
      WeightTrackerScreen(
        uid: widget.user.uid,
        workoutRepository: repos.workoutRepository,
      ),
      VoleyNutritionScreen(
        uid: widget.user.uid,
        athleteRepository: repos.athleteRepository,
      ),
      AthleteProfileScreen(
        user: widget.user,
        authRepository: repos.authRepository,
        athleteRepository: repos.athleteRepository,
      ),
    ];

    const titles = [
      'VoleyFit Pro · Rutinas',
      'Bitácora de Pesos',
      'Vóley & Nutrición',
      'Perfil del Atleta',
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.sports_volleyball_rounded, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                titles[_selectedIndex],
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('theme_toggle_btn'),
            tooltip: isDark ? 'Cambiar a Modo Claro' : 'Cambiar a Modo Oscuro',
            onPressed: widget.onToggleTheme,
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('ai_coach_fab'),
        backgroundColor: AppTheme.accentEmerald,
        foregroundColor: Colors.white,
        tooltip: 'Consultar al Coach IA',
        onPressed: () => AiCoachSheet.show(
          context,
          user: widget.user,
          aiCoachRepository: repos.aiCoachRepository,
          athleteRepository: repos.athleteRepository,
          workoutRepository: repos.workoutRepository,
        ),
        icon: const Icon(Icons.auto_awesome_rounded),
        label: const Text(
          'Coach IA',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.fitness_center_outlined),
            selectedIcon: Icon(Icons.fitness_center_rounded),
            label: 'Rutina',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart_rounded),
            label: 'Bitácora',
          ),
          NavigationDestination(
            icon: Icon(Icons.sports_volleyball_outlined),
            selectedIcon: Icon(Icons.sports_volleyball_rounded),
            label: 'Vóley/Dieta',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}
