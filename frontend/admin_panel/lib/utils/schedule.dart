/// Date / time checks shared by booking forms: nothing in the past.
library;

/// Error text when [date] (yyyy-mm-dd) is before today, or is today and
/// [time] (HH:mm or HH:mm:ss) has already gone. Null when it is fine.
String? pastDateTimeError(Object? date, [Object? time]) {
  final d = DateTime.tryParse('${date ?? ''}');
  if (d == null) return null;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  if (day.isBefore(today)) {
    return 'Date cannot be in the past. Choose today or a later date.';
  }
  final parts = '${time ?? ''}'.split(':');
  if (day == today && parts.length >= 2) {
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h != null && m != null && h * 60 + m <= now.hour * 60 + now.minute) {
      return 'Time has already passed. Choose a later time.';
    }
  }
  return null;
}

/// Weekday name the backend uses for [date] (yyyy-mm-dd), e.g. MONDAY.
String? weekdayOf(Object? date) {
  final d = DateTime.tryParse('${date ?? ''}');
  if (d == null) return null;
  const days = ['MONDAY', 'TUESDAY', 'WEDNESDAY', 'THURSDAY', 'FRIDAY',
    'SATURDAY', 'SUNDAY'];
  return days[d.weekday - 1];
}
