// Request bodies. Keys match the backend serializers exactly.
import '../../utils/json.dart';
import 'api_request.dart';

class RatingCreateRequest extends ApiRequest {
  const RatingCreateRequest({
    required this.assignmentId,
    required this.rating,
    this.review,
  });

  final int assignmentId;
  final int rating;
  final String? review;

  /// Builds the request from form values keyed by backend field name.
  factory RatingCreateRequest.fromForm(Json v) => RatingCreateRequest(
        assignmentId: asInt(v['assignment_id']),
        rating: asInt(v['rating']),
        review: v['review']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'assignment_id': assignmentId,
        'rating': rating,
        'review': review,
      });
}

class RatingUpdateRequest extends ApiRequest {
  const RatingUpdateRequest({
    required this.ratingId,
    this.rating,
    this.review,
  });

  final int ratingId;
  final int? rating;
  final String? review;

  /// Builds the request from form values keyed by backend field name.
  factory RatingUpdateRequest.fromForm(Json v) => RatingUpdateRequest(
        ratingId: asInt(v['rating_id']),
        rating: asIntOrNull(v['rating']),
        review: v['review']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'rating_id': ratingId,
        'rating': rating,
        'review': review,
      });
}

class RatingModerateRequest extends ApiRequest {
  const RatingModerateRequest({
    required this.ratingId,
    this.adminResponse,
  });

  final int ratingId;
  final String? adminResponse;

  /// Builds the request from form values keyed by backend field name.
  factory RatingModerateRequest.fromForm(Json v) => RatingModerateRequest(
        ratingId: asInt(v['rating_id']),
        adminResponse: v['admin_response']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'rating_id': ratingId,
        'admin_response': adminResponse,
      });
}
