// Request bodies. Keys match the backend serializers exactly.
import '../../utils/json.dart';
import 'api_request.dart';

class PlanCreateRequest extends ApiRequest {
  const PlanCreateRequest({
    required this.name,
    required this.price,
    this.description,
    this.durationType,
    this.durationDays,
    this.features,
    this.isActive,
  });

  final String name;
  final String price;
  final String? description;
  final String? durationType;
  final int? durationDays;
  final List<String>? features;
  final bool? isActive;

  /// Builds the request from form values keyed by backend field name.
  factory PlanCreateRequest.fromForm(Json v) => PlanCreateRequest(
        name: asString(v['name']),
        price: asString(v['price']),
        description: v['description']?.toString(),
        durationType: v['duration_type']?.toString(),
        durationDays: asIntOrNull(v['duration_days']),
        features: v['features'] == null ? null : asStringList(v['features']),
        isActive: v['is_active'] as bool?,
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'name': name,
        'price': price,
        'description': description,
        'duration_type': durationType,
        'duration_days': durationDays,
        'features': features,
        'is_active': isActive,
      });
}

class PlanUpdateRequest extends ApiRequest {
  const PlanUpdateRequest({
    required this.planId,
    this.lastUpdatedAt,
    this.name,
    this.price,
    this.description,
    this.durationType,
    this.durationDays,
    this.features,
    this.isActive,
  });

  final int planId;
  final String? lastUpdatedAt;
  final String? name;
  final String? price;
  final String? description;
  final String? durationType;
  final int? durationDays;
  final List<String>? features;
  final bool? isActive;

  /// Builds the request from form values keyed by backend field name.
  factory PlanUpdateRequest.fromForm(Json v) => PlanUpdateRequest(
        planId: asInt(v['plan_id']),
        lastUpdatedAt: v['last_updated_at']?.toString(),
        name: v['name']?.toString(),
        price: v['price']?.toString(),
        description: v['description']?.toString(),
        durationType: v['duration_type']?.toString(),
        durationDays: asIntOrNull(v['duration_days']),
        features: v['features'] == null ? null : asStringList(v['features']),
        isActive: v['is_active'] as bool?,
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'plan_id': planId,
        'last_updated_at': lastUpdatedAt,
        'name': name,
        'price': price,
        'description': description,
        'duration_type': durationType,
        'duration_days': durationDays,
        'features': features,
        'is_active': isActive,
      });
}

class SubscribeRequest extends ApiRequest {
  const SubscribeRequest({
    required this.plan,
    this.autoRenew,
    this.notes,
  });

  final int plan;
  final bool? autoRenew;
  final String? notes;

  /// Builds the request from form values keyed by backend field name.
  factory SubscribeRequest.fromForm(Json v) => SubscribeRequest(
        plan: asInt(v['plan']),
        autoRenew: v['auto_renew'] as bool?,
        notes: v['notes']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'plan': plan,
        'auto_renew': autoRenew,
        'notes': notes,
      });
}
