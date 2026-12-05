import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../core/utils/safe_notifier.dart';

/// Everything about logging in. Nothing else.
class LoginProvider extends ChangeNotifier with SafeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  bool _isLoading = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Returns true when the login worked.
  /// AuthGate then opens the app by itself.
  Future<bool> signIn({required String email, required String password}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return true;
    } on FirebaseAuthException catch (e) {
      debugPrint('LOGIN ERROR: ${e.code} - ${e.message}');
      _errorMessage = _messageFor(e.code);
      return false;
    } catch (e) {
      debugPrint('LOGIN ERROR: $e');
      _errorMessage = 'Something went wrong. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> sendPasswordResetEmail({required String email}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final actionCodeSettings = kIsWeb
          ? ActionCodeSettings(
              url: Uri.base
                  .replace(
                    queryParameters: const {'mode': 'resetPassword'},
                    fragment: '',
                  )
                  .toString(),
            )
          : null;
      await _auth.sendPasswordResetEmail(
        email: email.trim(),
        actionCodeSettings: actionCodeSettings,
      );
      return true;
    } on FirebaseAuthException catch (e) {
      debugPrint('PASSWORD RESET ERROR: ${e.code} - ${e.message}');
      _errorMessage = _resetMessageFor(e.code, e.message);
      return false;
    } catch (e) {
      debugPrint('PASSWORD RESET ERROR: $e');
      _errorMessage = 'Something went wrong. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> verifyPasswordResetCode(String code) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      return await _auth.verifyPasswordResetCode(code);
    } on FirebaseAuthException catch (e) {
      debugPrint('PASSWORD RESET CODE ERROR: ${e.code} - ${e.message}');
      _errorMessage = _messageForResetCode(e.code);
      return null;
    } catch (e) {
      debugPrint('PASSWORD RESET CODE ERROR: $e');
      _errorMessage = 'Could not verify this reset link. Request a new one.';
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> confirmPasswordReset({
    required String code,
    required String newPassword,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _auth.confirmPasswordReset(code: code, newPassword: newPassword);
      return true;
    } on FirebaseAuthException catch (e) {
      debugPrint('PASSWORD RESET CONFIRM ERROR: ${e.code} - ${e.message}');
      _errorMessage = _messageForResetCode(e.code);
      return false;
    } catch (e) {
      debugPrint('PASSWORD RESET CONFIRM ERROR: $e');
      _errorMessage = 'Could not update your password. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  String _resetMessageFor(String code, [String? details]) {
    if (details?.toLowerCase().contains('configuration_not_found') ?? false) {
      return 'Firebase Authentication is not configured to send password '
          'reset emails. Enable Email/Password sign-in in Firebase.';
    }

    switch (code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-not-found':
        return 'If an account exists for this email, you will receive a '
            'password reset link.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return 'No internet connection.';
      case 'operation-not-allowed':
      case 'configuration-not-found':
        return 'Email/Password sign-in is not enabled in Firebase.';
      case 'unknown':
        return 'Firebase could not send the reset email. Check that this '
            'Firebase project has Email/Password sign-in enabled, then try '
            'again. If the problem continues, check the Firebase Auth logs.';
      default:
        return 'Could not send the reset email ($code). Please try again.';
    }
  }

  String _messageForResetCode(String code) {
    switch (code) {
      case 'expired-action-code':
        return 'This reset link has expired. Request a new one.';
      case 'invalid-action-code':
        return 'This reset link is invalid or has already been used. '
            'Request a new one.';
      case 'weak-password':
        return 'Password must be at least 8 characters.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
        return 'No account was found for this reset link.';
      case 'network-request-failed':
        return 'No internet connection.';
      default:
        return 'Could not reset the password ($code). Please try again.';
    }
  }

  String _messageFor(String code) {
    switch (code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
      case 'invalid-email':
        return 'Incorrect email or password. Use Forgot password? to receive '
            'a password reset link at your registered email address.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return 'No internet connection.';
      case 'operation-not-allowed':
      case 'configuration-not-found':
        return 'Email/Password sign-in is not enabled in Firebase. '
            'Turn it on in Authentication > Sign-in method.';
      default:
        return 'Login failed ($code). Please try again.';
    }
  }
}
