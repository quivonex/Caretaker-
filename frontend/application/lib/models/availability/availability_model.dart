// Response models. Field names follow the backend serializers.
import '../../utils/json.dart';
import '../base_model.dart';

class AvailabilityModel extends BaseModel {
  const AvailabilityModel({
    required int id,
    required this.caretaker,
    required this.caretakerEmail,
    required this.day,
    required this.startTime,
    required this.endTime,
    required this.isAvailable,
    required this.createdAt,
    required this.updatedAt,
  }) : super(id);

  final int caretaker;
  final String caretakerEmail;
  final String day;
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
        startTime: asString(j['start_time']),
        endTime: asString(j['end_time']),
        isAvailable: asBool(j['is_available']),
        createdAt: asString(j['created_at']),
        updatedAt: asString(j['updated_at']),
      );
}
