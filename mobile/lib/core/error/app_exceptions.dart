/// Excepciones base de la aplicación VoleyFit Pro.
class AppException implements Exception {
  final String message;
  final String? code;

  const AppException(this.message, {this.code});

  @override
  String toString() => message;
}

class AuthException extends AppException {
  const AuthException(super.message, {super.code});
}

class DataException extends AppException {
  const DataException(super.message, {super.code});
}

/// Traductor de errores de Firebase Authentication a español claro.
class FirebaseAuthErrorHandler {
  static String getErrorMessage(String code, [String? fallbackMessage]) {
    switch (code) {
      case 'email-already-in-use':
        return 'El correo electrónico ya se encuentra registrado.';
      case 'weak-password':
        return 'La contraseña debe tener al menos 6 caracteres.';
      case 'invalid-email':
        return 'El formato del correo electrónico no es válido.';
      case 'user-not-found':
        return 'No existe ningún usuario registrado con este correo.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Correo electrónico o contraseña incorrectos.';
      case 'user-disabled':
        return 'Esta cuenta de usuario ha sido inhabilitada.';
      case 'too-many-requests':
        return 'Demasiados intentos fallidos. Inténtelo más tarde.';
      case 'operation-not-allowed':
        return 'El método de autenticación no está habilitado en Firebase.';
      case 'network-request-failed':
        return 'Error de red: verifique su conexión a internet.';
      default:
        return fallbackMessage != null && fallbackMessage.isNotEmpty
            ? 'Ocurrió un error: $fallbackMessage'
            : 'Ocurrió un error inesperado al procesar la autenticación.';
    }
  }
}
