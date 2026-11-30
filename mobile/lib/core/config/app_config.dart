/// Configuración global de VoleyFit Pro.
class AppConfig {
  /// Permite ejecutar la aplicación en modo offline/demo en memoria sin Firebase activo.
  static bool useDemoMode = false;

  /// Colección raíz aislada en Cloud Firestore para los datos de VoleyFit Pro.
  static const String firestoreRootCollection = 'voleyfit_usuarios';

  /// Versión de la aplicación alineada con pubspec.yaml.
  static const String appVersion = '1.0.0';
}
