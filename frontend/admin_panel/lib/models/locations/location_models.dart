// Response models. Field names follow the backend serializers.
import '../../utils/json.dart';
import '../base_model.dart';

class StateModel extends BaseModel {
  const StateModel({
    required int id,
    required this.name,
    required this.code,
    this.country,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    this.createdBy,
  }) : super(id);

  final String name;
  final String code;
  final String? country;
  final bool isActive;
  final String createdAt;
  final String updatedAt;
  final int? createdBy;

  factory StateModel.fromJson(Json j) => StateModel(
        id: asInt(j['id']),
        name: asString(j['name']),
        code: asString(j['code']),
        country: asStringOrNull(j['country']),
        isActive: asBool(j['is_active']),
        createdAt: asString(j['created_at']),
        updatedAt: asString(j['updated_at']),
        createdBy: asIntOrNull(j['created_by']),
      );
}

class DistrictModel extends BaseModel {
  const DistrictModel({
    required int id,
    required this.stateName,
    required this.name,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    required this.state,
  }) : super(id);

  final String stateName;
  final String name;
  final bool isActive;
  final String createdAt;
  final String updatedAt;
  final int state;

  factory DistrictModel.fromJson(Json j) => DistrictModel(
        id: asInt(j['id']),
        stateName: asString(j['state_name']),
        name: asString(j['name']),
        isActive: asBool(j['is_active']),
        createdAt: asString(j['created_at']),
        updatedAt: asString(j['updated_at']),
        state: asInt(j['state']),
      );
}

class TalukaModel extends BaseModel {
  const TalukaModel({
    required int id,
    required this.districtName,
    required this.stateName,
    required this.name,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    required this.district,
  }) : super(id);

  final String districtName;
  final String stateName;
  final String name;
  final bool isActive;
  final String createdAt;
  final String updatedAt;
  final int district;

  factory TalukaModel.fromJson(Json j) => TalukaModel(
        id: asInt(j['id']),
        districtName: asString(j['district_name']),
        stateName: asString(j['state_name']),
        name: asString(j['name']),
        isActive: asBool(j['is_active']),
        createdAt: asString(j['created_at']),
        updatedAt: asString(j['updated_at']),
        district: asInt(j['district']),
      );
}

class VillageModel extends BaseModel {
  const VillageModel({
    required int id,
    required this.talukaName,
    required this.districtName,
    required this.stateName,
    required this.name,
    this.pincode,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    required this.taluka,
  }) : super(id);

  final String talukaName;
  final String districtName;
  final String stateName;
  final String name;
  final String? pincode;
  final bool isActive;
  final String createdAt;
  final String updatedAt;
  final int taluka;

  factory VillageModel.fromJson(Json j) => VillageModel(
        id: asInt(j['id']),
        talukaName: asString(j['taluka_name']),
        districtName: asString(j['district_name']),
        stateName: asString(j['state_name']),
        name: asString(j['name']),
        pincode: asStringOrNull(j['pincode']),
        isActive: asBool(j['is_active']),
        createdAt: asString(j['created_at']),
        updatedAt: asString(j['updated_at']),
        taluka: asInt(j['taluka']),
      );
}
