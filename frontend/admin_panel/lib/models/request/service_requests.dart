// Request bodies. Keys match the backend serializers exactly.
import '../../utils/json.dart';
import 'api_request.dart';

class CategoryCreateRequest extends ApiRequest {
  const CategoryCreateRequest({
    required this.name,
    this.description,
  });

  final String name;
  final String? description;

  /// Builds the request from form values keyed by backend field name.
  factory CategoryCreateRequest.fromForm(Json v) => CategoryCreateRequest(
        name: asString(v['name']),
        description: v['description']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'name': name,
        'description': description,
      });
}

class ServiceCreateRequest extends ApiRequest {
  const ServiceCreateRequest({
    required this.category,
    required this.name,
    required this.description,
    required this.price,
    required this.durationMinutes,
    this.requirements,
  });

  final int category;
  final String name;
  final String description;
  final String price;
  final int durationMinutes;
  final String? requirements;

  /// Builds the request from form values keyed by backend field name.
  factory ServiceCreateRequest.fromForm(Json v) => ServiceCreateRequest(
        category: asInt(v['category']),
        name: asString(v['name']),
        description: asString(v['description']),
        price: asString(v['price']),
        durationMinutes: asInt(v['duration_minutes']),
        requirements: v['requirements']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'category': category,
        'name': name,
        'description': description,
        'price': price,
        'duration_minutes': durationMinutes,
        'requirements': requirements,
      });
}

class ServiceUpdateRequest extends ApiRequest {
  const ServiceUpdateRequest({
    required this.serviceId,
    this.lastUpdatedAt,
    this.category,
    this.name,
    this.description,
    this.price,
    this.durationMinutes,
    this.requirements,
  });

  final int serviceId;
  final String? lastUpdatedAt;
  final int? category;
  final String? name;
  final String? description;
  final String? price;
  final int? durationMinutes;
  final String? requirements;

  /// Builds the request from form values keyed by backend field name.
  factory ServiceUpdateRequest.fromForm(Json v) => ServiceUpdateRequest(
        serviceId: asInt(v['service_id']),
        lastUpdatedAt: v['last_updated_at']?.toString(),
        category: asIntOrNull(v['category']),
        name: v['name']?.toString(),
        description: v['description']?.toString(),
        price: v['price']?.toString(),
        durationMinutes: asIntOrNull(v['duration_minutes']),
        requirements: v['requirements']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'service_id': serviceId,
        'last_updated_at': lastUpdatedAt,
        'category': category,
        'name': name,
        'description': description,
        'price': price,
        'duration_minutes': durationMinutes,
        'requirements': requirements,
      });
}
