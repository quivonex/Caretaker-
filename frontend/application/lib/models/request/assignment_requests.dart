// Request bodies. Keys match the backend serializers exactly.
import '../../utils/json.dart';
import 'api_request.dart';

class AssignmentCreateRequest extends ApiRequest {
  const AssignmentCreateRequest({
    required this.careRequest,
    required this.caretaker,
    this.caretakers,
    this.adminNotes,
  });

  /// Send one request to several caretakers at once; the first one who
  /// accepts gets it.
  factory AssignmentCreateRequest.many({
    required int careRequest,
    required List<int> caretakers,
    String? adminNotes,
  }) =>
      AssignmentCreateRequest(
        careRequest: careRequest,
        caretaker: caretakers.first,
        caretakers: caretakers,
        adminNotes: adminNotes,
      );

  final int careRequest;
  final int caretaker;
  final List<int>? caretakers;
  final String? adminNotes;

  /// Builds the request from form values keyed by backend field name.
  factory AssignmentCreateRequest.fromForm(Json v) => AssignmentCreateRequest(
        careRequest: asInt(v['care_request']),
        caretaker: asInt(v['caretaker']),
        adminNotes: v['admin_notes']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'care_request': careRequest,
        'caretaker': caretaker,
        'caretakers': caretakers,
        'admin_notes': adminNotes,
      });
}

class AssignmentUpdateRequest extends ApiRequest {
  const AssignmentUpdateRequest({
    required this.assignmentId,
    this.adminNotes,
    this.caretakerRemarks,
    this.careRequest,
    this.caretaker,
  });

  final int assignmentId;
  final String? adminNotes;
  final String? caretakerRemarks;
  final int? careRequest;
  final int? caretaker;

  /// Builds the request from form values keyed by backend field name.
  factory AssignmentUpdateRequest.fromForm(Json v) => AssignmentUpdateRequest(
        assignmentId: asInt(v['assignment_id']),
        adminNotes: v['admin_notes']?.toString(),
        caretakerRemarks: v['caretaker_remarks']?.toString(),
        careRequest: asIntOrNull(v['care_request']),
        caretaker: asIntOrNull(v['caretaker']),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'assignment_id': assignmentId,
        'admin_notes': adminNotes,
        'caretaker_remarks': caretakerRemarks,
        'care_request': careRequest,
        'caretaker': caretaker,
      });
}

class AssignmentResponseRequest extends ApiRequest {
  const AssignmentResponseRequest({
    required this.assignmentId,
    this.caretakerRemarks,
  });

  final int assignmentId;
  final String? caretakerRemarks;

  /// Builds the request from form values keyed by backend field name.
  factory AssignmentResponseRequest.fromForm(Json v) => AssignmentResponseRequest(
        assignmentId: asInt(v['assignment_id']),
        caretakerRemarks: v['caretaker_remarks']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'assignment_id': assignmentId,
        'caretaker_remarks': caretakerRemarks,
      });
}
