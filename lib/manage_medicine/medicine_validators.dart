/// Rules for the New Item and Edit Medicine form.
class MedicineValidators {
  static String? required(String? value, String message) {
    if (value == null || value.trim().isEmpty) return message;
    return null;
  }

  /// A whole number above zero (used for mg and quantity).
  static String? positiveNumber(String? value, String what) {
    if (value == null || value.trim().isEmpty) return 'Please enter the $what';

    final number = int.tryParse(value.trim());
    if (number == null) return 'Numbers only';
    if (number <= 0) return 'The $what must be above zero';
    if (number > 100000) return 'That number is too large';
    return null;
  }

  /// The expiration date must be chosen and must be in the future.
  static String? expiry(DateTime? date) {
    if (date == null) return 'Please select the expiration date';

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final chosen = DateTime(date.year, date.month, date.day);

    if (!chosen.isAfter(today)) return 'Expiration date must be a future date';
    return null;
  }
}