/// Form validators used by the login and sign up screens.
class Validators {
  static String? fullName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) {
      return 'Please enter your full name';
    }
    if (!RegExp(r'^[\p{L} ]+$', unicode: true).hasMatch(name)) {
      return 'Use letters only';
    }
    if (name.length < 2) {
      return 'Name is too short';
    }
    return null;
  }

  static String? philippinesMobileNumber(String? value) {
    final phone = value?.trim() ?? '';
    if (phone.isEmpty) {
      return 'Please enter your mobile number';
    }
    if (!RegExp(r'^9\d{9}$').hasMatch(phone)) {
      return 'Enter 10 digits starting with 9';
    }
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your email';
    }
    final pattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!pattern.hasMatch(value.trim())) {
      return 'Please enter a valid email';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your password';
    }
    if (value.length < 8) {
      return 'Password must be at least 8 characters';
    }
    return null;
  }

  /// Login only checks that the password is not empty.
  static String? loginPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your password';
    }
    return null;
  }
}