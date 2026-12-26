// Response models. Field names follow the backend serializers.
import '../../utils/json.dart';
import '../base_model.dart';

class ServiceCategoryModel extends BaseModel {
  const ServiceCategoryModel({
    required int id,
    required this.name,
    this.description,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  }) : super(id);

  final String name;
  final String? description;
  final bool isActive;
  final String createdAt;
  final String updatedAt;

  factory ServiceCategoryModel.fromJson(Json j) => ServiceCategoryModel(
        id: asInt(j['id']),
        name: asString(j['name']),
        description: asStringOrNull(j['description']),
        isActive: asBool(j['is_active']),
        createdAt: asString(j['created_at']),
        updatedAt: asString(j['updated_at']),
      );
}

class CareServiceModel extends BaseModel {
  const CareServiceModel({
    required int id,
    required this.category,
    required this.categoryName,
    required this.name,
    required this.description,
    required this.price,
    required this.durationMinutes,
    this.requirements,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  }) : super(id);

  final int category;
  final String categoryName;
  final String name;
  final String description;
  final String price;
  final int durationMinutes;
  final String? requirements;
  final bool isActive;
  final String createdAt;
  final String updatedAt;

  factory CareServiceModel.fromJson(Json j) => CareServiceModel(
        id: asInt(j['id']),
        category: asInt(j['category']),
        categoryName: asString(j['category_name']),
        name: asString(j['name']),
        description: asString(j['description']),
        price: asString(j['price']),
        durationMinutes: asInt(j['duration_minutes']),
        requirements: asStringOrNull(j['requirements']),
        isActive: asBool(j['is_active']),
        createdAt: asString(j['created_at']),
        updatedAt: asString(j['updated_at']),
      );

  Json toJson() => <String, dynamic>{
        'id': id,
        'category': category,
        'category_name': categoryName,
        'name': name,
        'description': description,
        'price': price,
        'duration_minutes': durationMinutes,
        'requirements': requirements,
        'is_active': isActive,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };
}
