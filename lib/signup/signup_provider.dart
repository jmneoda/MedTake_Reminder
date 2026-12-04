import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../core/utils/safe_notifier.dart';
import '../core/utils/save_helper.dart';

/// Everything about creating an account. Nothing else.
class SignUpProvider extends ChangeNotifier with SafeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  bool _isLoading = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Returns true when the account and profile were created.
  Future<bool> signUp({
    required String fullName,
    required String birthdate,
    required String gender,
    required String email,
    required String mobileNumber,
    required String address,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final name = fullName.trim();
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user!;
      await user.updateDisplayName(name);

      // users/{uid} (same fields the Profile module uses)
      try {
        await _db
            .collection('users')
            .doc(user.uid)
            .set({
              'fullName': name,
              'birthdate': birthdate,
              'gender': gender,
              'email': email.trim(),
              'mobileNumber': mobileNumber.trim(),
              'address': address.trim(),
              'photoBase64': '',
              'createdAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true))
            .timeout(firestoreSaveTimeout);
      } catch (e) {
        debugPrint('SIGN UP PROFILE SAVE ERROR: ${describeSaveError(e)}');
      }

      await user.reload();
      return true;
    } on FirebaseAuthException catch (e) {
      debugPrint('SIGN UP ERROR: ${e.code} - ${e.message}');
      _errorMessage = _messageFor(e.code);
      return false;
    } catch (e) {
      debugPrint('SIGN UP ERROR: $e');
      _errorMessage = 'Something went wrong. Please try again.';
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

  String _messageFor(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'This email already has an account. Please sign in.';
      case 'weak-password':
        return 'Password must be at least 8 characters.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'network-request-failed':
        return 'No internet connection.';
      case 'operation-not-allowed':
      case 'configuration-not-found':
        return 'Email/Password sign-in is not enabled in Firebase. '
            'Turn it on in Authentication > Sign-in method.';
      default:
        return 'Sign up failed ($code). Please try again.';
    }
  }
}
