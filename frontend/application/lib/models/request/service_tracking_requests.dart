// Request bodies. Keys match the backend serializers exactly.
import '../../utils/json.dart';
import 'api_request.dart';

class TrackingStartRequest extends ApiRequest {
  const TrackingStartRequest({
    required this.assignmentId,
    this.startLocation,
    this.notes,
  });

  final int assignmentId;
  final String? startLocation;
  final String? notes;

  /// Builds the request from form values keyed by backend field name.
  factory TrackingStartRequest.fromForm(Json v) => TrackingStartRequest(
        assignmentId: asInt(v['assignment_id']),
        startLocation: v['start_location']?.toString(),
        notes: v['notes']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'assignment_id': assignmentId,
        'start_location': startLocation,
        'notes': notes,
      });
}

class TrackingCompleteRequest extends ApiRequest {
  const TrackingCompleteRequest({
    required this.trackingId,
    this.endLocation,
    this.notes,
  });

  final int trackingId;
  final String? endLocation;
  final String? notes;

  /// Builds the request from form values keyed by backend field name.
  factory TrackingCompleteRequest.fromForm(Json v) => TrackingCompleteRequest(
        trackingId: asInt(v['tracking_id']),
        endLocation: v['end_location']?.toString(),
        notes: v['notes']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'tracking_id': trackingId,
        'end_location': endLocation,
        'notes': notes,
      });
}

class TrackingUpdateRequest extends ApiRequest {
  const TrackingUpdateRequest({
    required this.trackingId,
    this.serviceDate,
    this.startLocation,
    this.endLocation,
    this.notes,
  });

  final int trackingId;
  final String? serviceDate;
  final String? startLocation;
  final String? endLocation;
  final String? notes;

  /// Builds the request from form values keyed by backend field name.
  factory TrackingUpdateRequest.fromForm(Json v) => TrackingUpdateRequest(
        trackingId: asInt(v['tracking_id']),
        serviceDate: v['service_date']?.toString(),
        startLocation: v['start_location']?.toString(),
        endLocation: v['end_location']?.toString(),
        notes: v['notes']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'tracking_id': trackingId,
        'service_date': serviceDate,
        'start_location': startLocation,
        'end_location': endLocation,
        'notes': notes,
      });
}

class TrackingCancelRequest extends ApiRequest {
  const TrackingCancelRequest({
    required this.trackingId,
    this.notes,
  });

  final int trackingId;
  final String? notes;

  /// Builds the request from form values keyed by backend field name.
  factory TrackingCancelRequest.fromForm(Json v) => TrackingCancelRequest(
        trackingId: asInt(v['tracking_id']),
        notes: v['notes']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'tracking_id': trackingId,
        'notes': notes,
      });
}
