/// Client side checks that mirror backend rules.
typedef Validator = String? Function(String value);

class Validators {
  Validators._();

  static String? email(String v) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v) ? null : 'Enter a valid email';

  static String? phone(String v) =>
      RegExp(r'^[6-9]\d{9}$').hasMatch(v)
          ? null
          : 'Phone number must be 10 digits starting with 6-9';

  static String? pincode(String v) =>
      RegExp(r'^[1-9]\d{5}$').hasMatch(v)
          ? null
          : 'Pincode must be 6 digits starting with 1-9';

  static String? password(String v) {
    if (v.length < 8) return 'Use at least 8 characters';
    if (RegExp(r'^\d+$').hasMatch(v)) return 'Password cannot be digits only';
    return null;
  }

  static String? integer(String v) =>
      int.tryParse(v) != null ? null : 'Enter a whole number';

  static String? decimal(String v) {
    final d = double.tryParse(v);
    return d != null && d.isFinite && d >= 0 ? null : 'Enter a valid amount';
  }

  static String? rating(String v) {
    final n = int.tryParse(v);
    return n != null && n >= 1 && n <= 5 ? null : 'Enter 1 to 5';
  }
}
