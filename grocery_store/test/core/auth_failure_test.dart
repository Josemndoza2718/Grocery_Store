import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_store/core/errors/failure.dart';

void main() {
  group('AuthFailure.fromCode', () {
    test('every wrong-credentials code gets the same generic message', () {
      // invalid-credential: projects with email enumeration protection
      // (default since 2023). The rest: older projects / SDKs.
      for (final code in [
        'invalid-credential',
        'INVALID_LOGIN_CREDENTIALS',
        'user-not-found',
        'wrong-password',
      ]) {
        final failure = AuthFailure.fromCode(code);
        expect(failure.message, AuthFailure.invalidCredentialsMessage,
            reason: code);
        expect(failure.code, code);
      }
    });

    test('known codes have specific Spanish messages', () {
      expect(AuthFailure.fromCode('email-already-in-use').message,
          contains('Ya existe una cuenta'));
      expect(AuthFailure.fromCode('weak-password').message,
          contains('débil'));
      expect(AuthFailure.fromCode('too-many-requests').message,
          contains('Demasiados intentos'));
      expect(AuthFailure.fromCode('network-request-failed').message,
          contains('conexión'));
      expect(AuthFailure.fromCode('user-disabled').message,
          contains('deshabilitada'));
      expect(AuthFailure.fromCode('invalid-email').message,
          contains('inválido'));
    });

    test('unknown codes do not leak technical details to the user', () {
      final failure = AuthFailure.fromCode('internal-error');
      expect(failure.message, isNot(contains('internal-error')));
      expect(failure.code, 'internal-error');
    });
  });
}
