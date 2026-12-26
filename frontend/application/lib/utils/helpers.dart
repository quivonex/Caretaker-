/// Formatting helpers.
class Fmt {
  Fmt._();

  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static String two(int n) => n.toString().padLeft(2, '0');

  static String assignmentLabel(int number) => 'Assignment $number';

  /// `IN_PROGRESS` -> `In progress`.
  static String label(String? value) {
    if (value == null || value.isEmpty) return '-';
    final text = value.replaceAll('_', ' ').toLowerCase();
    return text[0].toUpperCase() + text.substring(1);
  }

  /// `9876543212` -> `98******12`. Used until a caretaker accepts a request.
  static String maskPhone(String? phone) {
    final digits = (phone ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.length < 4) return digits.isEmpty ? '-' : '******';
    final last10 =
        digits.length > 10 ? digits.substring(digits.length - 10) : digits;
    return '${last10.substring(0, 2)}'
        '${'*' * (last10.length - 4)}'
        '${last10.substring(last10.length - 2)}';
  }

  /// A phone the backend already masked keeps its stars; a plain one is
  /// masked here unless [visible].
  static String phone(String? phone, {required bool visible}) {
    if (phone == null || phone.isEmpty) return '-';
    if (visible || phone.contains('*')) return phone;
    return maskPhone(phone);
  }

  static String text(String? value) =>
      (value == null || value.isEmpty) ? '-' : value;

  static String? date(String? iso) {
    if (iso == null) return null;
    final d = DateTime.tryParse(iso);
    if (d == null) return iso;
    return '${two(d.day)} ${_months[d.month - 1]} ${d.year}';
  }

  static String? dateTime(String? iso) {
    if (iso == null) return null;
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return iso;
    final d = parsed.toLocal();
    return '${two(d.day)} ${_months[d.month - 1]} ${d.year}, ${two(d.hour)}:${two(d.minute)}';
  }

  /// `09:30:00` -> `09:30`.
  static String? time(String? value) {
    if (value == null) return null;
    return value.length >= 5 ? value.substring(0, 5) : value;
  }

  /// Formats a doctor's name with "Dr. " prefix without duplicating it if
  /// already present (e.g. "Dr. Apte", "Dr Apte", "डॉ. आपटे").
  static String doctorName(String? name) {
    if (name == null || name.trim().isEmpty) return '';
    final trimmed = name.trim();
    final lower = trimmed.toLowerCase();
    if (lower.startsWith('dr.') ||
        lower.startsWith('dr ') ||
        trimmed.startsWith('डॉ.') ||
        trimmed.startsWith('डॉ ')) {
      return trimmed;
    }
    return 'Dr. $trimmed';
  }

  static String? money(String? value) => value == null ? null : '₹ $value';

  static String yesNo(bool value) => value ? 'Yes' : 'No';

  static String apiDate(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';

  static Map<String, int> countBy<T>(Iterable<T> items, String Function(T) key) {
    final result = <String, int>{};
    for (final item in items) {
      final k = key(item);
      result[k] = (result[k] ?? 0) + 1;
    }
    return result;
  }
}
