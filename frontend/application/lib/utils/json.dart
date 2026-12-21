/// Small, tolerant readers for backend JSON values.
typedef Json = Map<String, dynamic>;

String asString(dynamic v, [String fallback = '']) =>
    v == null ? fallback : '$v';

String? asStringOrNull(dynamic v) {
  if (v == null) return null;
  final s = '$v';
  return s.isEmpty ? null : s;
}

int asInt(dynamic v, [int fallback = 0]) => asIntOrNull(v) ?? fallback;

int? asIntOrNull(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v);
  return null;
}

bool asBool(dynamic v) => v == true || v == 'true';

Json asJson(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

List<Json> asJsonList(dynamic v) => v is List
    ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
    : <Json>[];

List<String> asStringList(dynamic v) =>
    v is List ? v.map((e) => '$e').toList() : <String>[];

Map<String, int> asCountMap(dynamic v) =>
    asJson(v).map((key, value) => MapEntry(key, asInt(value)));

/// Whole years between [dob] (ISO date) and today, or null.
int? ageFromDob(String? dob) {
  final d = dob == null ? null : DateTime.tryParse(dob);
  if (d == null) return null;
  final now = DateTime.now();
  var years = now.year - d.year;
  if (now.month < d.month || (now.month == d.month && now.day < d.day)) {
    years--;
  }
  return years < 0 ? null : years;
}
