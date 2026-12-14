// Request bodies. Keys match the backend serializers exactly.
import '../../utils/json.dart';
import 'api_request.dart';

class ComplaintCreateRequest extends ApiRequest {
  const ComplaintCreateRequest({
    required this.subject,
    required this.description,
    this.assignmentId,
    this.equipmentRequestId,
    this.category,
    this.priority,
  });

  final String subject;
  final String description;
  final int? assignmentId;
  final int? equipmentRequestId;
  final String? category;
  final String? priority;

  /// Builds the request from form values keyed by backend field name.
  factory ComplaintCreateRequest.fromForm(Json v) => ComplaintCreateRequest(
        subject: asString(v['subject']),
        description: asString(v['description']),
        assignmentId: asIntOrNull(v['assignment_id']),
        equipmentRequestId: asIntOrNull(v['equipment_request_id']),
        category: v['category']?.toString(),
        priority: v['priority']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'subject': subject,
        'description': description,
        'assignment_id': assignmentId,
        'equipment_request_id': equipmentRequestId,
        'category': category,
        'priority': priority,
      });
}

class ComplaintUpdateRequest extends ApiRequest {
  const ComplaintUpdateRequest({
    required this.complaintId,
    this.subject,
    this.description,
  });

  final int complaintId;
  final String? subject;
  final String? description;

  /// Builds the request from form values keyed by backend field name.
  factory ComplaintUpdateRequest.fromForm(Json v) => ComplaintUpdateRequest(
        complaintId: asInt(v['complaint_id']),
        subject: v['subject']?.toString(),
        description: v['description']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'complaint_id': complaintId,
        'subject': subject,
        'description': description,
      });
}

class ComplaintAssignRequest extends ApiRequest {
  const ComplaintAssignRequest({
    required this.complaintId,
    required this.assignedTo,
  });

  final int complaintId;
  final int assignedTo;

  /// Builds the request from form values keyed by backend field name.
  factory ComplaintAssignRequest.fromForm(Json v) => ComplaintAssignRequest(
        complaintId: asInt(v['complaint_id']),
        assignedTo: asInt(v['assigned_to']),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'complaint_id': complaintId,
        'assigned_to': assignedTo,
      });
}

class ComplaintStatusRequest extends ApiRequest {
  const ComplaintStatusRequest({
    required this.complaintId,
    required this.status,
    this.resolutionNotes,
  });

  final int complaintId;
  final String status;
  final String? resolutionNotes;

  /// Builds the request from form values keyed by backend field name.
  factory ComplaintStatusRequest.fromForm(Json v) => ComplaintStatusRequest(
        complaintId: asInt(v['complaint_id']),
        status: asString(v['status']),
        resolutionNotes: v['resolution_notes']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'complaint_id': complaintId,
        'status': status,
        'resolution_notes': resolutionNotes,
      });
}
