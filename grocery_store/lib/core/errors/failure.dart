/// Base class for all failures in the application.
///
/// All specific failure types extend this class to maintain consistency
/// across the application's error handling.
abstract class Failure {
  final String message;
  final String? code;

  const Failure({required this.message, this.code});

  @override
  String toString() => 'Failure(message: $message, code: $code)';
}

/// Failure related to network/server issues.
class ServerFailure extends Failure {
  const ServerFailure({
    super.message = 'Error de conexión con el servidor',
    super.code,
  });
}

/// Failure related to Firestore operations.
class FirestoreFailure extends Failure {
  const FirestoreFailure({
    required super.message,
    super.code,
  });

  factory FirestoreFailure.fromCode(String code) {
    switch (code) {
      case 'permission-denied':
        return const FirestoreFailure(
          message: 'No tienes permisos para realizar esta operación',
          code: 'permission-denied',
        );
      case 'not-found':
        return const FirestoreFailure(
          message: 'El documento solicitado no existe',
          code: 'not-found',
        );
      case 'already-exists':
        return const FirestoreFailure(
          message: 'El documento ya existe',
          code: 'already-exists',
        );
      case 'resource-exhausted':
        return const FirestoreFailure(
          message: 'Se excedió el límite de recursos. Intenta más tarde',
          code: 'resource-exhausted',
        );
      case 'unavailable':
        return const FirestoreFailure(
          message: 'Servicio no disponible. Verifica tu conexión',
          code: 'unavailable',
        );
      case 'cancelled':
        return const FirestoreFailure(
          message: 'La operación fue cancelada',
          code: 'cancelled',
        );
      case 'deadline-exceeded':
        return const FirestoreFailure(
          message: 'La operación tardó demasiado. Intenta de nuevo',
          code: 'deadline-exceeded',
        );
      default:
        return FirestoreFailure(
          message: 'Error en la base de datos: $code',
          code: code,
        );
    }
  }
}

/// Failure related to Firebase Authentication.
class AuthFailure extends Failure {
  const AuthFailure({
    required super.message,
    super.code,
  });

  /// Message shown when the email/password pair is not valid.
  ///
  /// Firebase projects with email enumeration protection (the default since
  /// 2023) answer `invalid-credential` both for an unknown email and for a
  /// wrong password; older projects still send `user-not-found` /
  /// `wrong-password`. All of them get the same message on purpose, so the
  /// app does not reveal which emails have an account.
  static const String invalidCredentialsMessage =
      'Correo o contraseña incorrectos.';

  factory AuthFailure.fromCode(String code) {
    switch (code) {
      case 'invalid-credential':
      case 'INVALID_LOGIN_CREDENTIALS':
      case 'user-not-found':
      case 'wrong-password':
        return AuthFailure(message: invalidCredentialsMessage, code: code);
      case 'missing-password':
        return const AuthFailure(
          message: 'Ingresa tu contraseña',
          code: 'missing-password',
        );
      case 'invalid-email':
        return const AuthFailure(
          message: 'El formato del correo electrónico es inválido',
          code: 'invalid-email',
        );
      case 'email-already-in-use':
        return const AuthFailure(
          message: 'Ya existe una cuenta con ese correo electrónico',
          code: 'email-already-in-use',
        );
      case 'weak-password':
        return const AuthFailure(
          message: 'La contraseña es demasiado débil',
          code: 'weak-password',
        );
      case 'user-disabled':
        return const AuthFailure(
          message: 'Esta cuenta ha sido deshabilitada',
          code: 'user-disabled',
        );
      case 'too-many-requests':
        return const AuthFailure(
          message: 'Demasiados intentos. Intenta más tarde',
          code: 'too-many-requests',
        );
      case 'network-request-failed':
        return const AuthFailure(
          message: 'Error de red. Verifica tu conexión a internet',
          code: 'network-request-failed',
        );
      case 'operation-not-allowed':
        return const AuthFailure(
          message: 'El inicio de sesión con correo no está habilitado',
          code: 'operation-not-allowed',
        );
      default:
        return AuthFailure(
          message: 'No se pudo completar la operación. Inténtalo de nuevo.',
          code: code,
        );
    }
  }
}

/// Failure raised when a sale cannot be completed because of stock problems
/// (insufficient quantity or a product that no longer exists).
class StockFailure extends Failure {
  const StockFailure({
    required super.message,
    super.code = 'insufficient-stock',
  });
}

/// Failure when joining a store with an invitation code.
class InvitationFailure extends Failure {
  const InvitationFailure({required super.message, super.code});

  static const invalid = InvitationFailure(
    message: 'El código no existe. Revisa que lo hayas escrito bien.',
    code: 'invitation-invalid',
  );
  static const used = InvitationFailure(
    message: 'Este código ya fue usado. Pide uno nuevo al dueño de la tienda.',
    code: 'invitation-used',
  );
  static const expired = InvitationFailure(
    message: 'Este código caducó. Pide uno nuevo al dueño de la tienda.',
    code: 'invitation-expired',
  );
  static const alreadyEmployee = InvitationFailure(
    message: 'Ya perteneces a una tienda. Abandónala antes de unirte a otra.',
    code: 'already-employee',
  );
  static const ownStore = InvitationFailure(
    message: 'No puedes unirte como empleado a tu propia tienda.',
    code: 'own-store',
  );
}

/// Failure related to local cache/storage (Sembast).
class CacheFailure extends Failure {
  const CacheFailure({
    super.message = 'Error al acceder al almacenamiento local',
    super.code,
  });
}

/// Failure for unexpected/unknown errors.
class UnknownFailure extends Failure {
  const UnknownFailure({
    super.message = 'Ocurrió un error inesperado',
    super.code,
  });

  factory UnknownFailure.fromException(Object exception) {
    return UnknownFailure(
      message: 'Error inesperado: ${exception.toString()}',
    );
  }
}
