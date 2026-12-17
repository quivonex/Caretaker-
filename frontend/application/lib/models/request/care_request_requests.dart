// Request bodies. Keys match the backend serializers exactly.
import '../../utils/json.dart';
import 'api_request.dart';

class CareRequestCreateRequest extends ApiRequest {
  const CareRequestCreateRequest({
    required this.patient,
    required this.service,
    required this.address,
    required this.preferredDate,
    this.preferredTime,
    this.durationDays,
    this.medicalCondition,
    this.injuryDetails,
    this.additionalRequirements,
  });

  final int patient;
  final int service;
  final int address;
  final String preferredDate;
  final String? preferredTime;
  final int? durationDays;
  final String? medicalCondition;
  final String? injuryDetails;
  final String? additionalRequirements;

  /// Builds the request from form values keyed by backend field name.
  factory CareRequestCreateRequest.fromForm(Json v) => CareRequestCreateRequest(
        patient: asInt(v['patient']),
        service: asInt(v['service']),
        address: asInt(v['address']),
        preferredDate: asString(v['preferred_date']),
        preferredTime: v['preferred_time']?.toString(),
        durationDays: asIntOrNull(v['duration_days']),
        medicalCondition: v['medical_condition']?.toString(),
        injuryDetails: v['injury_details']?.toString(),
        additionalRequirements: v['additional_requirements']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'patient': patient,
        'service': service,
        'address': address,
        'preferred_date': preferredDate,
        'preferred_time': preferredTime,
        'duration_days': durationDays,
        'medical_condition': medicalCondition,
        'injury_details': injuryDetails,
        'additional_requirements': additionalRequirements,
      });
}

class CareRequestUpdateRequest extends ApiRequest {
  const CareRequestUpdateRequest({
    required this.requestId,
    this.patient,
    this.service,
    this.address,
    this.preferredDate,
    this.preferredTime,
    this.durationDays,
    this.medicalCondition,
    this.injuryDetails,
    this.additionalRequirements,
  });

  final int requestId;
  final int? patient;
  final int? service;
  final int? address;
  final String? preferredDate;
  final String? preferredTime;
  final int? durationDays;
  final String? medicalCondition;
  final String? injuryDetails;
  final String? additionalRequirements;

  /// Builds the request from form values keyed by backend field name.
  factory CareRequestUpdateRequest.fromForm(Json v) => CareRequestUpdateRequest(
        requestId: asInt(v['request_id']),
        patient: asIntOrNull(v['patient']),
        service: asIntOrNull(v['service']),
        address: asIntOrNull(v['address']),
        preferredDate: v['preferred_date']?.toString(),
        preferredTime: v['preferred_time']?.toString(),
        durationDays: asIntOrNull(v['duration_days']),
        medicalCondition: v['medical_condition']?.toString(),
        injuryDetails: v['injury_details']?.toString(),
        additionalRequirements: v['additional_requirements']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'request_id': requestId,
        'patient': patient,
        'service': service,
        'address': address,
        'preferred_date': preferredDate,
        'preferred_time': preferredTime,
        'duration_days': durationDays,
        'medical_condition': medicalCondition,
        'injury_details': injuryDetails,
        'additional_requirements': additionalRequirements,
      });
}

class CareRequestStatusRequest extends ApiRequest {
  const CareRequestStatusRequest({
    required this.requestId,
    required this.status,
    this.adminNotes,
    this.rejectionReason,
  });

  final int requestId;
  final String status;
  final String? adminNotes;
  final String? rejectionReason;

  /// Builds the request from form values keyed by backend field name.
  factory CareRequestStatusRequest.fromForm(Json v) => CareRequestStatusRequest(
        requestId: asInt(v['request_id']),
        status: asString(v['status']),
        adminNotes: v['admin_notes']?.toString(),
        rejectionReason: v['rejection_reason']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'request_id': requestId,
        'status': status,
        'admin_notes': adminNotes,
        'rejection_reason': rejectionReason,
      });
}
