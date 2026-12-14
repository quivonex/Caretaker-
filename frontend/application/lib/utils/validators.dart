/// Client side checks that mirror backend rules.
typedef Validator = String? Function(String value);

class Validators {
  Validators._();

  static String? email(String v) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v) ? null : 'Enter a valid email';

  static String? phone(String v) =>
      RegExp(r'^\d{10,15}$').hasMatch(v) ? null : 'Enter 10 to 15 digits';

  static String? pincode(String v) =>
      RegExp(r'^\d{6}$').hasMatch(v) ? null : 'Pincode must be 6 digits';

  static String? password(String v) =>
      v.length >= 8 ? null : 'Use at least 8 characters';

  static String? integer(String v) =>
      int.tryParse(v) != null ? null : 'Enter a whole number';

  static String? decimal(String v) =>
      double.tryParse(v) != null && double.parse(v) >= 0 ? null : 'Enter a valid amount';

  static String? rating(String v) {
    final n = int.tryParse(v);
    return n != null && n >= 1 && n <= 5 ? null : 'Enter 1 to 5';
  }
}
