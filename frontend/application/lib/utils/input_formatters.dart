import 'package:flutter/services.dart';

/// IFSC: 4 letters, 0, then 6 letters/digits. Typed text becomes capitals
/// and anything else is dropped, e.g. "sbin 0001234" -> "SBIN0001234".
class IfscFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final raw = newValue.text.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');
    final out = StringBuffer();
    for (var i = 0; i < raw.length && out.length < 11; i++) {
      final ch = raw[i];
      final pos = out.length;
      final isLetter = RegExp('[A-Z]').hasMatch(ch);
      if (pos < 4 && !isLetter) continue; // bank code: letters
      if (pos == 4 && ch != '0') {
        // 5th character is always 0
        out.write('0');
        if (out.length < 11 && ch != '0') out.write(ch);
        continue;
      }
      out.write(ch);
    }
    final text = out.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// UPI id: lower case, no spaces.
class UpiFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final text = newValue.text.toLowerCase().replaceAll(' ', '');
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Digits only.
final digitsOnly = FilteringTextInputFormatter.digitsOnly;
