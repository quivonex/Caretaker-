// Response models. Field names follow the backend serializers.
import '../../utils/json.dart';
import '../base_model.dart';

class RatingModel extends BaseModel {
  const RatingModel({
    required int id,
    required this.customerEmail,
    required this.caretakerEmail,
    this.moderatedByEmail,
    required this.rating,
    this.review,
    required this.isApproved,
    this.adminResponse,
    this.moderatedAt,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    required this.assignment,
    required this.customer,
    required this.caretaker,
    this.moderatedBy,
  }) : super(id);

  final String customerEmail;
  final String caretakerEmail;
  final String? moderatedByEmail;
  final int rating;
  final String? review;
  final bool isApproved;
  final String? adminResponse;
  final String? moderatedAt;
  final bool isActive;
  final String createdAt;
  final String updatedAt;
  final int assignment;
  final int customer;
  final int caretaker;
  final int? moderatedBy;

  factory RatingModel.fromJson(Json j) => RatingModel(
        id: asInt(j['id']),
        customerEmail: asString(j['customer_email']),
        caretakerEmail: asString(j['caretaker_email']),
        moderatedByEmail: asStringOrNull(j['moderated_by_email']),
        rating: asInt(j['rating']),
        review: asStringOrNull(j['review']),
        isApproved: asBool(j['is_approved']),
        adminResponse: asStringOrNull(j['admin_response']),
        moderatedAt: asStringOrNull(j['moderated_at']),
        isActive: asBool(j['is_active']),
        createdAt: asString(j['created_at']),
        updatedAt: asString(j['updated_at']),
        assignment: asInt(j['assignment']),
        customer: asInt(j['customer']),
        caretaker: asInt(j['caretaker']),
        moderatedBy: asIntOrNull(j['moderated_by']),
      );
}
