import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:grocery_store/core/errors/failure.dart';
import 'package:grocery_store/data/repositories/local/prefs.dart';

class LoginProvider with ChangeNotifier {
  static const String _unexpectedError =
      'Ocurrió un error inesperado. Inténtalo de nuevo.';

  bool _isPasswordVisible = false;
  bool _isPasswordConfirmVisible = false;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isLoggedIn = false; // <-- NUEVA VARIABLE DE ESTADO
  final _firestore = FirebaseFirestore.instance;
  bool _isResetLinkSent = false;

  bool get isPasswordVisible => _isPasswordVisible;
  bool get isPasswordConfirmVisible => _isPasswordConfirmVisible;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isLoggedIn => _isLoggedIn; // <-- NUEVO GETTER
  bool get isResetLinkSent => _isResetLinkSent;

  void togglePasswordVisibility() {
    _isPasswordVisible = !_isPasswordVisible;
    notifyListeners();
  }

  // Nuevo toggle para la confirmación de contraseña
  void togglePasswordConfirmVisibility() {
    _isPasswordConfirmVisible = !_isPasswordConfirmVisible;
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        // Copy-pasted emails often carry spaces.
        email: email.trim(),
        password: password,
      );

      _isLoggedIn = true;
      _isLoading = false;
      notifyListeners();
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      _errorMessage = AuthFailure.fromCode(e.code).message;
      notifyListeners();
      debugPrint('Login error: ${e.code}');
    } catch (e) {
      _isLoading = false;
      _errorMessage = _unexpectedError;
      notifyListeners();
      debugPrint('Login unexpected error: $e');
    }
  }

  Future<void> signOut() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await FirebaseAuth.instance.signOut();
      _isLoggedIn = false; // <-- CAMBIAMOS EL ESTADO A FALSE AL CERRAR SESIÓN
      Prefs.clear();
      // Ya no necesitamos manejar _isLoggedIn, el StreamBuilder en main.dart lo hará por nosotros.
    } catch (e) {
      _errorMessage = 'Ocurrió un error al cerrar sesión.';
      debugPrint('Sign out error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<UserCredential?> signUp({
    required String email,
    required String password,
    required String name,
    required String phone,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    UserCredential? userCredential;

    try {
      // 1. Crear el usuario en Firebase Authentication
      userCredential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = userCredential.user;
      if (user != null) {
        // 2. Guardar los metadatos en Cloud Firestore
        // La colección será 'users' y el ID del documento será el UID de Firebase Auth.

        await _firestore.collection('users').doc(user.uid).set({
          'name': name,
          'email': email.trim(),
          'phone': phone,
          'createdAt':
              FieldValue.serverTimestamp(), // Marca de tiempo del servidor
        });

        // 3. Opcional: Actualizar el nombre del usuario en Auth
        await user.updateDisplayName(name);
      }

      _isLoading = false;
      notifyListeners();
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      _errorMessage = AuthFailure.fromCode(e.code).message;
      notifyListeners();
      debugPrint('Sign up error: ${e.code}');
      userCredential = null;
    } catch (e) {
      _isLoading = false;
      _errorMessage = _unexpectedError;
      notifyListeners();
      debugPrint('Sign up unexpected error: $e');

      // 🚨 PASO CRÍTICO: Si la escritura en Firestore falla, elimina el usuario de AUTH.
      if (FirebaseAuth.instance.currentUser != null) {
        await FirebaseAuth.instance.currentUser!.delete();
      }
      userCredential = null;
    }

    return userCredential;
  }

  Future<void> recoverPassword(String email) async {
    _isLoading = true;
    _errorMessage = null;
    _isResetLinkSent = false; // Resetear estado antes de comenzar
    notifyListeners();

    try {
      // 1. Llamar al método de Firebase para enviar el enlace
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim());

      // 2. Si el envío es exitoso
      _isResetLinkSent = true;
      _isLoading = false;
      notifyListeners();
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      _errorMessage = AuthFailure.fromCode(e.code).message;
      notifyListeners();
      debugPrint('Password reset error: ${e.code}');
    } catch (e) {
      _isLoading = false;
      _errorMessage =
          'Ocurrió un error inesperado al solicitar el cambio de contraseña.';
      notifyListeners();
    }
  }

  // Método para resetear el estado del enlace (útil si el usuario vuelve a la pantalla)
  void resetPasswordRecoveryState() {
    _isResetLinkSent = false;
    _errorMessage = null;
    notifyListeners();
  }
}
