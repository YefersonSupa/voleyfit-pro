# 🏐 VoleyFit Pro · Plataforma Web PWA & App Móvil Nativa (Flutter + Firebase)

[![Abrir Web PWA](https://img.shields.io/badge/Web_PWA-TOCA_AQU%C3%8D_PARA_ENTRAR-orange?style=for-the-badge&logo=googlechrome&logoColor=white)](https://yefersonsupa.github.io/voleyfit-pro/)
[![Descargar PDF](https://img.shields.io/badge/Descargar-PDF_Oficial-blue?style=for-the-badge&logo=adobeacrobatreader&logoColor=white)](https://yefersonsupa.github.io/voleyfit-pro/RUTINA_VOLEYFIT_PRO.pdf)

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Auth_%26_Firestore_Offline-FFCA28?logo=firebase&logoColor=black)](https://firebase.google.com)
[![Tests](https://img.shields.io/badge/Tests-25%2F25_Passing-brightgreen?logo=checkmarx&logoColor=white)](.github/workflows/mobile_ci.yml)
[![Linter](https://img.shields.io/badge/Flutter_Analyze-0_Issues-brightgreen)](.github/workflows/mobile_ci.yml)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

> 🚀 **[👉 HAZ CLIC AQUÍ PARA ABRIR LA WEB APP INTERACTIVA EN TU CELULAR 👈](https://yefersonsupa.github.io/voleyfit-pro/)**
>
> *(O descárgate el PDF completo para verlo sin internet: [Descargar PDF Oficial](https://yefersonsupa.github.io/voleyfit-pro/RUTINA_VOLEYFIT_PRO.pdf))*

---

## 📋 Tabla de Contenidos
1. [Aplicación Móvil Nativa Flutter (`mobile/`)](#-aplicación-móvil-nativa-flutter-mobile)
2. [Estructura del Repositorio](#-estructura-del-repositorio)
3. [Instalación y Ejecución de la App Móvil](#-instalación-y-ejecución-de-la-app-móvil)
4. [Diagnóstico Biomecánico & Objetivos](#-diagnóstico-biomecánico--objetivos)
5. [Estructura Científica de los 7 Días](#-estructura-científica-de-los-7-días)
6. [Pesos Actualizados y Progresión](#-pesos-actualizados-progresión-nov-2026)
7. [Nutrición Económica para Estudiantes](#-nutrición-económica-para-estudiantes-superávit-limpio)
8. [Protocolo de Blindaje para Voleibol](#-protocolo-de-blindaje-para-voleibol)
9. [Autor y Créditos](#-autor-y-créditos)

---

## 📱 Aplicación Móvil Nativa Flutter (`mobile/`)

Además de la PWA original alojada en GitHub Pages, el proyecto ahora incluye una aplicación móvil nativa en **Flutter** desarrollada bajo **Clean Architecture (Feature-First)**, diseño **Material 3** (paleta profesional azul/índigo estilo *CloudJournal* con Modo Oscuro y Modo Claro) y backend **Firebase** con soporte **Offline-First**:

### Características Técnicas Destacadas:
- **Autenticación en la Nube:** Registro, login y recuperación de contraseña con `FirebaseAuth` (y `MockAuthRepository` automático para ejecución desacoplada).
- **Base de Datos Offline-First (`Cloud Firestore`):** Caché SQLite persistente ilimitada + escritura atómica con `WriteBatch` y tiempos de espera defensivos (`.timeout(2s)`). Puedes registrar tus series y pesos en el gimnasio **incluso sin conexión (Modo Avión)** sin bloqueos de pantalla; los datos se sincronizan en la nube al recuperar señal.
- **Rutina Completa de 7 Días (Gym ↔ En Casa):** Conmutador instantáneo entre la rutina completa de gimnasio (38 ejercicios) y la alternativa en casa sin equipamiento, con técnicas detalladas, errores a evitar, variantes Plan B/C y enlaces a video.
- **Temporizador de Descanso Integrado:** Presets rápidos (`45s`, `60s`, `90s`, `120s`), ajustes `±15s` y retroalimentación háptica al terminar.
- **Bitácora Pro & Sobrecarga Progresiva:** Cálculo automático de Récords Personales (PR), historial cronológico, buscador en vivo y retroalimentación instantánea según la regla de **Doble Progresión (RIR 1-2)**.
- **Coach Biomecánico IA Multimodal (`features/ai_coach/`):** Botón flotante global con arquitectura Multi-Proveedor BYOK (**Google Gemini** con selector de modelo, **OpenAI ChatGPT** y **Anthropic Claude**). Posee acceso integral al contexto del atleta (antropometría, últimos pesos y dieta), memoria conversacional persistente en Firestore, guardrails deportivos estrictos, identificación de máquinas con cámara y **auto-actualización de la Ficha Médica** escaneando reportes del nutricionista.
- **Módulos de Vóley, Nutrición y Ficha Médica:** Calentamiento pre-partido en cancha (12 min), checklist diario de superávit (2,850 kcal), ficha médica editable y avatar persistente en el dispositivo.
- **Integración Continua (CI):** Pipeline en GitHub Actions (`.github/workflows/mobile_ci.yml`) que verifica `flutter analyze --fatal-infos` y la suite de 25 pruebas automatizadas.

---

## 📂 Estructura del Repositorio

```text
voleyfit-repo/
├── .github/workflows/mobile_ci.yml   # Pipeline CI/CD (Analyze + Unit/Widget Tests)
├── index.html                        # PWA Web interactiva (GitHub Pages)
├── sw.js / manifest.json             # Service Worker y manifiesto PWA
├── RUTINA_VOLEYFIT_PRO.pdf           # Guía descargable offline
├── mobile/                           # Aplicación móvil nativa Flutter
│   ├── android/                      # Configuración Gradle, Adaptive Icons, Splash
│   ├── assets/                       # Iconos y recursos gráficos nativos
│   ├── lib/
│   │   ├── core/                     # Config, Excepciones, Tema Material 3 (CloudJournal)
│   │   ├── features/
│   │   │   ├── ai_coach/             # Coach IA Universal (Gemini/ChatGPT/Claude + OCR Ficha)
│   │   │   ├── auth/                 # Login, Registro, Recuperación, AuthGate
│   │   │   ├── workouts/             # Rutinas 7 Días (Gym/Casa), Temporizador, Bitácora
│   │   │   ├── athlete/              # Vóley Pre-Partido, Dieta Mercado, Glosario, Ficha Médica
│   │   │   └── home/                 # Navegación principal e Inyección de Dependencias
│   │   ├── firebase_options.dart     # Configuración multipantalla de Firebase
│   │   └── main.dart                 # Punto de entrada con persistencia offline Firestore
│   ├── test/                         # Suite de pruebas unitarias y de widgets (25 tests)
│   ├── CHANGELOG.md                  # Historial semántico de versiones
│   └── pubspec.yaml                  # Dependencias de Flutter y generadores de assets
├── .gitignore                        # Exclusión estricta de builds, cachés y secretos
├── .gitattributes                    # Normalización de saltos de línea y binarios
└── LICENSE                           # Licencia MIT
```

---

## 💻 Instalación y Ejecución de la App Móvil

### Requisitos Previos
- **Flutter SDK** (`>= 3.13.x`) y **Dart SDK**
- **Android Studio / SDK** (o dispositivo físico con depuración USB activada)

### Pasos Reproducibles
1. **Clonar el repositorio y entrar al módulo móvil:**
   ```bash
   git clone https://github.com/YefersonSupa/voleyfit-pro.git
   cd voleyfit-pro/mobile
   ```
2. **Instalar dependencias:**
   ```bash
   flutter pub get
   ```
3. **Ejecutar análisis estático y pruebas unitarias:**
   ```bash
   flutter analyze --fatal-infos
   flutter test
   ```
4. **Ejecutar en tu celular físico (Modo Release optimizado):**
   ```bash
   flutter run --release
   ```
   *(O compilar el APK instalable con `flutter build apk --release`)*.

---

## 1. Diagnóstico Biomecánico & Objetivos

* **Estatura:** 1.72 m
* **Peso Inicial:** 55.3 kg (8.8% grasa, 28.3 kg masa muscular).
* **Meta Fase 1 (Semanas 1-8):** 60.0 kg a 62.0 kg (+0.5 kg por semana de masa limpia).
* **Meta Fase 2 (Mes 6):** 65.0 kg a 66.0 kg (cuerpo atlético, cintura delgada, hombros 3D, espalda en V y salto vertical intacto).
* **Objetivos Clave:**
  1. **Estética Masculina:** Énfasis en deltoides (hombros redondos), dorsal ancho (forma de V), pectoral superior y brazos.
  2. **Rendimiento en Voleibol:** Máxima altura de salto vertical mediante triple extensión, reactividad del tendón de Aquiles y potencia de rotación en el remate.
  3. **Blindaje contra Lesiones:** Prevención de tendinopatía rotuliana (*jumper's knee*) con isometrías y refuerzo del manguito rotador del hombro.
  4. **Periodización de 7 Días Sin Sobreentrenamiento:** División estratégica entre 4 días de carga muscular intensa y 3 días de potencia, recuperación activa, core y movilidad.

---

## 2. Estructura Científica de los 7 Días

| Día | Nombre de la Sesión | Enfoque Principal | Tipo de Carga |
| :--- | :--- | :--- | :--- |
| **Día 1 (Lun)** | Torso Hipertrofia & Salud Escapular | Pecho plano con barra, Dorsal V-Taper, Hombro, Face Pulls | Hipertrofia (RPE 7-8) |
| **Día 2 (Mar)** | Pierna Fuerza & Salto Vertical | Saltos CMJ, Prensa 45°, Búlgara, Hip Thrust en Máquina, Gemelos | Potencia & Fuerza |
| **Día 3 (Mié)** | Recuperación Activa & Blindaje Voley | Wall Sit Isométrico, Manguito Rotador, Core & Movilidad | Cero fatiga del SNC |
| **Día 4 (Jue)** | Torso Fuerza & Potencia de Remate | Pecho Inclinado, Remo Unilateral, Máquina Rotación Torso, Brazos | Hipertrofia & Potencia |
| **Día 5 (Vie)** | Activación Gym + Partido de Vóley | Saltos PAP, Wall Sit analgésico, Activación dorsal/hombro, Partido Oficial | Potencia & Cancha |
| **Día 6 (Sáb)** | Cadena Posterior + Hombros 3D & Brazos | Peso Muerto Rumano, Leg Curl, Sóleo, Militar, Laterales + Vóley Tarde | Fuerza & Estética |
| **Día 7 (Dom)** | Regeneración Total & Movilidad | Apertura torácica, Estiramiento Psoas/Cadera, Ducha caliente/Sauna | Relajación y Salud |

### Alternativa 🏠 Entrena en Casa (100% Peso Corporal Sin Material)
* **Días de Hipertrofia (Días 1, 2, 4 y 6):** Reemplazo completo en casa con tempo lento `3-1-1`, pausas isométricas y progresiones unilaterales.
* **Días Matutinos al Despertar (Días 3, 5 y 7):** Rutina distinta de 10–15 min ni bien te levantas para movilidad articular (Mié), activación reactiva pre-partido (Vie) y reset dominical (Dom).

---

## 3. Pesos Actualizados (Progresión Nov 2026)

Tras superar las cargas iniciales de adaptación, la rutina incorpora marcas reales y escala proporcionalmente bajo la **Regla de Doble Progresión (RIR 1-2)**:

* **Press de Banca Plano:** **30 kg con barra** (o 12–14 kg por mancuerna).
* **Press Militar Sentado:** **8 kg a 10 kg** por mancuerna (11 reps logradas con 8 kg).
* **Elevaciones Laterales:** **6 kg** por mancuerna (9 reps logradas → meta 12 limpias).
* **Remo en Polea Baja:** **29 kg a 32.5 kg** en placas (11 reps logradas con 29 kg).
* **Jalón al Pecho en Polea:** **11 kg a 15 kg**.
* **Remo Unilateral:** **12 kg a 14 kg** por brazo (12 reps logradas con 12 kg).
* **Prensa 45° / Hack:** **55 kg a 65 kg** en discos (50 kg × 12 reps superado).
* **Hip Thrust en Máquina:** **10 kg a 12.5 kg** (progresión tras lograr 7.5 kg × 12 reps).

---

## 4. Nutrición Económica para Estudiantes (Superávit Limpio)

* **Objetivo Diario:** **2,850 kcal** (122g Proteína · 395g Carbohidratos · 68g Grasas Saludables).
* **Menú de Mercado (S/ 12 - 14 al día):** Desayuno potente con avena y 3 huevos, snacks fríos portátiles para la mochila (pan con palta/queso y shaker de avena), almuerzo universitario con truco proteico (huevo/atún extra) y cena ligera post-gym.

---

## 5. Protocolo de Blindaje para Voleibol

* **Rodilla de Saltador (Tendón Rotuliano):** Isometría en *Wall Sit* (4 × 45s) y aterrizaje silencioso siempre sobre metatarsos doblando rodillas y caderas.
* **Hombro del Rematador:** *Face Pulls* en polea alta y rotaciones externas para compensar el impulso del remate.

---

## 👨‍💻 Autor y Créditos
* **Autor / Desarrollador:** Yeferson Supa Cusipaucar
* **Licencia:** Distribuido bajo la licencia [MIT](LICENSE).
