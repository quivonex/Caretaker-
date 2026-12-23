// Response models. Field names follow the backend serializers.
import '../../utils/json.dart';
import '../base_model.dart';

class AvailabilityModel extends BaseModel {
  const AvailabilityModel({
    required int id,
    required this.caretaker,
    required this.caretakerEmail,
    required this.day,
    this.slotDate,
    required this.startTime,
    required this.endTime,
    required this.isAvailable,
    required this.createdAt,
    required this.updatedAt,
  }) : super(id);

  final int caretaker;
  final String caretakerEmail;
  final String day;

  /// Date of the slot (yyyy-mm-dd). Null for old weekly slots.
  final String? slotDate;
  final String startTime;
  final String endTime;
  final bool isAvailable;
  final String createdAt;
  final String updatedAt;

  factory AvailabilityModel.fromJson(Json j) => AvailabilityModel(
        id: asInt(j['id']),
        caretaker: asInt(j['caretaker']),
        caretakerEmail: asString(j['caretaker_email']),
        day: asString(j['day']),
        slotDate: asStringOrNull(j['slot_date']),
        startTime: asString(j['start_time']),
        endTime: asString(j['end_time']),
        isAvailable: asBool(j['is_available']),
        createdAt: asString(j['created_at']),
        updatedAt: asString(j['updated_at']),
      );

  /// "Monday" or, for a dated slot, "Monday, 22 Dec 2026".
  String get dayLabel {
    final name = day.isEmpty
        ? ''
        : day[0].toUpperCase() + day.substring(1).toLowerCase();
    final d = DateTime.tryParse(slotDate ?? '');
    if (d == null) return name;
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug',
      'Sep', 'Oct', 'Nov', 'Dec'];
    return '$name, ${d.day.toString().padLeft(2, '0')} ${months[d.month - 1]} ${d.year}';
  }
}
