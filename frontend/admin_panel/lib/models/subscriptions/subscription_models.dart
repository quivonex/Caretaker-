// Response models. Field names follow the backend serializers.
import '../../utils/json.dart';
import '../base_model.dart';

class PlanModel extends BaseModel {
  const PlanModel({
    required int id,
    required this.name,
    this.description,
    this.durationType,
    this.durationDays,
    required this.price,
    this.features,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  }) : super(id);

  final String name;
  final String? description;
  final String? durationType;
  final int? durationDays;
  final String price;
  final dynamic features;
  final bool isActive;
  final String createdAt;
  final String updatedAt;

  factory PlanModel.fromJson(Json j) => PlanModel(
        id: asInt(j['id']),
        name: asString(j['name']),
        description: asStringOrNull(j['description']),
        durationType: asStringOrNull(j['duration_type']),
        durationDays: asIntOrNull(j['duration_days']),
        price: asString(j['price']),
        features: j['features'],
        isActive: asBool(j['is_active']),
        createdAt: asString(j['created_at']),
        updatedAt: asString(j['updated_at']),
      );

  Json toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'description': description,
        'duration_type': durationType,
        'duration_days': durationDays,
        'price': price,
        'features': features,
        'is_active': isActive,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };
}

class SubscriptionModel extends BaseModel {
  const SubscriptionModel({
    required int id,
    required this.customer,
    required this.customerEmail,
    required this.plan,
    required this.planName,
    required this.planPrice,
    this.startDate,
    required this.endDate,
    required this.status,
    required this.autoRenew,
    this.paymentReference,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  }) : super(id);

  final int customer;
  final String customerEmail;
  final int plan;
  final String planName;
  final String planPrice;
  final String? startDate;
  final String endDate;
  final String status;
  final bool autoRenew;
  final String? paymentReference;
  final String? notes;
  final String createdAt;
  final String updatedAt;

  factory SubscriptionModel.fromJson(Json j) => SubscriptionModel(
        id: asInt(j['id']),
        customer: asInt(j['customer']),
        customerEmail: asString(j['customer_email']),
        plan: asInt(j['plan']),
        planName: asString(j['plan_name']),
        planPrice: asString(j['plan_price']),
        startDate: asStringOrNull(j['start_date']),
        endDate: asString(j['end_date']),
        status: asString(j['status']),
        autoRenew: asBool(j['auto_renew']),
        paymentReference: asStringOrNull(j['payment_reference']),
        notes: asStringOrNull(j['notes']),
        createdAt: asString(j['created_at']),
        updatedAt: asString(j['updated_at']),
      );
}
