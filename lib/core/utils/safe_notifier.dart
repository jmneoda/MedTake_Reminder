import 'package:flutter/foundation.dart';

/// Stops the "used after being disposed" error.
/// When login succeeds, the Login screen is removed and its provider is
/// disposed. This keeps the provider from notifying after that.
mixin SafeNotifier on ChangeNotifier {
  bool _isDisposed = false;

  @override
  void notifyListeners() {
    if (!_isDisposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}