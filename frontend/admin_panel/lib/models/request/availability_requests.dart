// Request bodies. Keys match the backend serializers exactly.
import '../../utils/json.dart';
import 'api_request.dart';

class AvailabilityCreateRequest extends ApiRequest {
  const AvailabilityCreateRequest({
    required this.day,
    required this.startTime,
    required this.endTime,
    this.isAvailable,
  });

  final String day;
  final String startTime;
  final String endTime;
  final bool? isAvailable;

  /// Builds the request from form values keyed by backend field name.
  factory AvailabilityCreateRequest.fromForm(Json v) => AvailabilityCreateRequest(
        day: asString(v['day']),
        startTime: asString(v['start_time']),
        endTime: asString(v['end_time']),
        isAvailable: v['is_available'] as bool?,
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'day': day,
        'start_time': startTime,
        'end_time': endTime,
        'is_available': isAvailable,
      });
}

class AvailabilityUpdateRequest extends ApiRequest {
  const AvailabilityUpdateRequest({
    required this.availabilityId,
    this.day,
    this.startTime,
    this.endTime,
    this.isAvailable,
  });

  final int availabilityId;
  final String? day;
  final String? startTime;
  final String? endTime;
  final bool? isAvailable;

  /// Builds the request from form values keyed by backend field name.
  factory AvailabilityUpdateRequest.fromForm(Json v) => AvailabilityUpdateRequest(
        availabilityId: asInt(v['availability_id']),
        day: v['day']?.toString(),
        startTime: v['start_time']?.toString(),
        endTime: v['end_time']?.toString(),
        isAvailable: v['is_available'] as bool?,
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'availability_id': availabilityId,
        'day': day,
        'start_time': startTime,
        'end_time': endTime,
        'is_available': isAvailable,
      });
}
