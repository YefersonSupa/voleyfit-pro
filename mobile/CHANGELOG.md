# Changelog - VoleyFit Pro Mobile

Todas las modificaciones notables en la aplicación móvil serán documentadas formalmente.
El formato se basa en [Keep a Changelog](https://keepachangelog.com/es-ES/1.0.0/),
y este proyecto se rige por [Semantic Versioning](https://semver.org/lang/es/).

## [1.0.0] - 2026-11-29
### Added
- Migración completa de la plataforma web VoleyFit Pro a Flutter con Clean Architecture.
- Sistema de diseño Material 3 inspirado en la paleta profesional azul/índigo de CloudJournal (Modo Oscuro y Modo Claro).
- Integración de Firebase Authentication y Cloud Firestore con persistencia offline ilimitada (soporte en gimnasio sin cobertura).
- Guardado atómico (`WriteBatch`) con tiempos de espera defensivos (`.timeout(2s)`) para evitar bloqueos en Modo Avión.
- Rutina de 7 Días completa (Gimnasio y alternativa En Casa 100% sin material) con 38 ejercicios detallados, biofeedback, errores comunes y variantes Plan B / Plan C.
- Bitácora Pro de pesos con cálculo automático de PRs y asistente de Sobrecarga Progresiva (Doble Progresión RIR 1-2).
- Temporizador de descanso integrado (45s, 60s, 90s, 120s, ajustes ±15s y vibración háptica).
- Módulo de Vóley Pre-Partido (12 min), Dieta de Mercado (2,850 kcal) con checklist diario y Ficha Médica antropométrica editable.
- Iconos adaptativos para Android 13+ y Splash Screen nativo.
- Suite automatizada de pruebas unitarias y de widgets.
