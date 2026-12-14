/// Orders table cells: numbers and shown dates by value, the rest as text.
class SortKey {
  SortKey._();

  static const List<String> _months = [
    'jan', 'feb', 'mar', 'apr', 'may', 'jun',
    'jul', 'aug', 'sep', 'oct', 'nov', 'dec',
  ];

  /// `05 Jan 2026` or `05 Jan 2026, 14:30`.
  static final RegExp _date = RegExp(
      r'^(\d{2}) ([a-z]{3}) (\d{4})(?:, (\d{2}):(\d{2}))?$');

  static num? _number(String text) {
    final date = _date.firstMatch(text);
    if (date != null) {
      final month = _months.indexOf(date.group(2)!) + 1;
      if (month > 0) {
        return DateTime(
          int.parse(date.group(3)!),
          month,
          int.parse(date.group(1)!),
          int.parse(date.group(4) ?? '0'),
          int.parse(date.group(5) ?? '0'),
        ).millisecondsSinceEpoch;
      }
    }
    return num.tryParse(text.replaceAll('₹', '').replaceAll(',', '').trim());
  }

  static int compare(String? a, String? b) {
    final x = (a ?? '').trim().toLowerCase();
    final y = (b ?? '').trim().toLowerCase();
    final nx = _number(x);
    final ny = _number(y);
    if (nx != null && ny != null) return nx.compareTo(ny);
    return x.compareTo(y);
  }
}
