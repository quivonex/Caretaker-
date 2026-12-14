// Response models. Field names follow the backend serializers.
import '../../utils/json.dart';
import '../base_model.dart';

class ComplaintModel extends BaseModel {
  const ComplaintModel({
    required int id,
    required this.customerEmail,
    this.caretakerEmail,
    this.assignedToEmail,
    required this.complaintNumber,
    this.category,
    required this.subject,
    required this.description,
    this.priority,
    required this.status,
    this.resolutionNotes,
    this.resolvedAt,
    this.closedAt,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    required this.customer,
    this.caretaker,
    this.assignment,
    this.assignedTo,
    this.equipmentRequest,
    this.equipmentName,
    this.raisedByEmail,
    this.raisedByRole,
  }) : super(id);

  final String customerEmail;
  final String? caretakerEmail;
  final String? assignedToEmail;
  final String complaintNumber;
  final String? category;
  final String subject;
  final String description;
  final String? priority;
  final String status;
  final String? resolutionNotes;
  final String? resolvedAt;
  final String? closedAt;
  final bool isActive;
  final String createdAt;
  final String updatedAt;
  final int customer;
  final int? caretaker;
  final int? assignment;
  final int? assignedTo;
  final int? equipmentRequest;
  final String? equipmentName;
  final String? raisedByEmail;
  final String? raisedByRole;

  factory ComplaintModel.fromJson(Json j) => ComplaintModel(
        id: asInt(j['id']),
        customerEmail: asString(j['customer_email'], '-'),
        caretakerEmail: asStringOrNull(j['caretaker_email']),
        assignedToEmail: asStringOrNull(j['assigned_to_email']),
        complaintNumber: asString(j['complaint_number']),
        category: asStringOrNull(j['category']),
        subject: asString(j['subject']),
        description: asString(j['description']),
        priority: asStringOrNull(j['priority']),
        status: asString(j['status']),
        resolutionNotes: asStringOrNull(j['resolution_notes']),
        resolvedAt: asStringOrNull(j['resolved_at']),
        closedAt: asStringOrNull(j['closed_at']),
        isActive: asBool(j['is_active']),
        createdAt: asString(j['created_at']),
        updatedAt: asString(j['updated_at']),
        customer: asInt(j['customer']),
        caretaker: asIntOrNull(j['caretaker']),
        assignment: asIntOrNull(j['assignment']),
        assignedTo: asIntOrNull(j['assigned_to']),
        equipmentRequest: asIntOrNull(j['equipment_request']),
        equipmentName: asStringOrNull(j['equipment_name']),
        raisedByEmail: asStringOrNull(j['raised_by_email']),
        raisedByRole: asStringOrNull(j['raised_by_role']),
      );
}
