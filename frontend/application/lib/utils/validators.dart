/// Client side checks that mirror backend rules.
typedef Validator = String? Function(String value);

class Validators {
  Validators._();

  static String? email(String v) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v) ? null : 'Enter a valid email';

  /// Caretakers must be 18 to 45 years old.
  static const int caretakerMinAge = 18;
  static const int caretakerMaxAge = 45;

  static String? caretakerDob(String v) {
    final d = DateTime.tryParse(v);
    if (d == null) return 'Choose the date of birth';
    final now = DateTime.now();
    var age = now.year - d.year;
    if (now.month < d.month || (now.month == d.month && now.day < d.day)) {
      age--;
    }
    if (age < caretakerMinAge) return 'Caretaker must be at least $caretakerMinAge';
    if (age > caretakerMaxAge) {
      return 'Age limit is $caretakerMaxAge years (this is $age)';
    }
    return null;
  }

  /// 12 digit Aadhaar, spaces allowed, cannot start with 0 or 1.
  static String? aadhaar(String v) =>
      RegExp(r'^[2-9]\d{11}$').hasMatch(v.replaceAll(' ', ''))
          ? null
          : 'Aadhaar number is 12 digits';

  static String? phone(String v) =>
      RegExp(r'^[6-9]\d{9}$').hasMatch(v)
          ? null
          : 'Phone must be 10 digits starting with 6-9';

  static String? pincode(String v) =>
      RegExp(r'^[1-9]\d{5}$').hasMatch(v)
          ? null
          : 'Pincode must be 6 digits starting with 1-9';

  /// Non-empty password check for sign-in.
  static String? password(String v) =>
      v.isNotEmpty ? null : 'Enter your password';

  /// New password for registration, reset or change password.
  /// Must be at least 8 characters and not all digits.
  static String? newPassword(String v) {
    if (v.length < 8) return 'Use at least 8 characters';
    if (RegExp(r'^\d+$').hasMatch(v)) {
      return 'Password cannot be only digits';
    }
    return null;
  }

  static String? integer(String v) =>
      int.tryParse(v) != null ? null : 'Enter a whole number';

  static String? decimal(String v) {
    final d = double.tryParse(v);
    return d != null && d.isFinite && d >= 0 ? null : 'Enter a valid amount';
  }

  static String? ifsc(String v) => RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$').hasMatch(v)
      ? null
      : 'IFSC is 11 characters, e.g. SBIN0001234';

  static String? upi(String v) =>
      RegExp(r'^[a-z0-9.\-_]{2,256}@[a-z][a-z0-9]{1,64}$').hasMatch(v)
          ? null
          : 'Enter a valid UPI ID, e.g. name@okaxis';

  static String? accountNumber(String v) =>
      RegExp(r'^\d{9,18}$').hasMatch(v) ? null : 'Account number is 9 to 18 digits';

  static String? rating(String v) {
    final n = int.tryParse(v);
    return n != null && n >= 1 && n <= 5 ? null : 'Enter 1 to 5';
  }
}
