import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'features/ai_coach/data/in_memory_ai_coach_repository.dart';
import 'features/ai_coach/data/universal_ai_coach_repository.dart';
import 'features/ai_coach/domain/ai_coach_repository.dart';
import 'features/athlete/data/firestore_athlete_repository.dart';
import 'features/athlete/data/in_memory_athlete_repository.dart';
import 'features/athlete/domain/athlete_repository.dart';
import 'features/auth/data/firebase_auth_repository.dart';
import 'features/auth/data/mock_auth_repository.dart';
import 'features/auth/domain/auth_repository.dart';
import 'features/auth/presentation/auth_gate.dart';
import 'features/home/home_screen.dart';
import 'features/workouts/data/firestore_workout_repository.dart';
import 'features/workouts/data/in_memory_workout_repository.dart';
import 'features/workouts/domain/workout_repository.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es', null);

  bool firebaseInitialized = false;
  final options = DefaultFirebaseOptions.currentPlatform;
  final bool hasDummyKey =
      options.apiKey.contains('Dummy') || options.apiKey.isEmpty;

  if (!hasDummyKey && !AppConfig.useDemoMode) {
    try {
      await Firebase.initializeApp(options: options);
      // Habilitar caché persistente ilimitada en Firestore para uso offline en gimnasio
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      );
      firebaseInitialized = true;
    } catch (e) {
      debugPrint('Firebase no inicializado. Activando modo offline demo: $e');
      AppConfig.useDemoMode = true;
    }
  } else {
    AppConfig.useDemoMode = true;
  }

  final AuthRepository authRepository =
      firebaseInitialized && !AppConfig.useDemoMode
      ? FirebaseAuthRepository()
      : MockAuthRepository();

  final WorkoutRepository workoutRepository =
      firebaseInitialized && !AppConfig.useDemoMode
      ? FirestoreWorkoutRepository()
      : InMemoryWorkoutRepository();

  final AthleteRepository athleteRepository =
      firebaseInitialized && !AppConfig.useDemoMode
      ? FirestoreAthleteRepository()
      : InMemoryAthleteRepository();

  final AiCoachRepository aiCoachRepository =
      firebaseInitialized && !AppConfig.useDemoMode
      ? UniversalAiCoachRepository()
      : InMemoryAiCoachRepository();

  runApp(
    VoleyFitApp(
      authRepository: authRepository,
      workoutRepository: workoutRepository,
      athleteRepository: athleteRepository,
      aiCoachRepository: aiCoachRepository,
    ),
  );
}

class VoleyFitApp extends StatefulWidget {
  final AuthRepository authRepository;
  final WorkoutRepository workoutRepository;
  final AthleteRepository athleteRepository;
  final AiCoachRepository? aiCoachRepository;

  const VoleyFitApp({
    super.key,
    required this.authRepository,
    required this.workoutRepository,
    required this.athleteRepository,
    this.aiCoachRepository,
  });

  @override
  State<VoleyFitApp> createState() => _VoleyFitAppState();
}

class _VoleyFitAppState extends State<VoleyFitApp> {
  // Inicia en modo oscuro deportivo CloudJournal por defecto (conmutador disponible)
  ThemeMode _themeMode = ThemeMode.dark;
  late final AiCoachRepository _effectiveAiCoachRepo =
      widget.aiCoachRepository ?? InMemoryAiCoachRepository();

  void _toggleTheme() {
    setState(() {
      _themeMode =
          _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider(
      authRepository: widget.authRepository,
      workoutRepository: widget.workoutRepository,
      athleteRepository: widget.athleteRepository,
      aiCoachRepository: _effectiveAiCoachRepo,
      child: MaterialApp(
        title: 'VoleyFit Pro',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: _themeMode,
        home: AuthGate(
          authRepository: widget.authRepository,
          authenticatedBuilder: (context, user) => HomeScreen(
            user: user,
            currentThemeMode: _themeMode,
            onToggleTheme: _toggleTheme,
          ),
        ),
      ),
    );
  }
}
