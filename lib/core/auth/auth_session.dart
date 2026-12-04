import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Knows who is logged in. Used by the whole app.
/// (Login and Sign up have their own providers in their own folders.)
class AuthSession extends ChangeNotifier {
  AuthSession() {
    _subscription = _auth.userChanges().listen((user) {
      _user = user;
      _isReady = true;
      notifyListeners();
    });
  }

  final FirebaseAuth _auth = FirebaseAuth.instance;
  late final StreamSubscription<User?> _subscription;

  User? _user;
  bool _isReady = false; // true after Firebase reports the first user state

  User? get user => _user;
  bool get isReady => _isReady;
  bool get isLoggedIn => _user != null;
  String get fullName => _user?.displayName ?? '';

  Future<void> signOut() => _auth.signOut();

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}