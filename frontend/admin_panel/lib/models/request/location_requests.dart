// Request bodies. Keys match the backend serializers exactly.
import '../../utils/json.dart';
import 'api_request.dart';

class StateCreateRequest extends ApiRequest {
  const StateCreateRequest({
    required this.name,
    required this.code,
    this.country,
    this.isActive,
  });

  final String name;
  final String code;
  final String? country;
  final bool? isActive;

  /// Builds the request from form values keyed by backend field name.
  factory StateCreateRequest.fromForm(Json v) => StateCreateRequest(
        name: asString(v['name']),
        code: asString(v['code']),
        country: v['country']?.toString(),
        isActive: v['is_active'] as bool?,
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'name': name,
        'code': code,
        'country': country,
        'is_active': isActive,
      });
}

class StateUpdateRequest extends ApiRequest {
  const StateUpdateRequest({
    required this.stateId,
    this.name,
    this.code,
    this.country,
    this.isActive,
  });

  final int stateId;
  final String? name;
  final String? code;
  final String? country;
  final bool? isActive;

  /// Builds the request from form values keyed by backend field name.
  factory StateUpdateRequest.fromForm(Json v) => StateUpdateRequest(
        stateId: asInt(v['state_id']),
        name: v['name']?.toString(),
        code: v['code']?.toString(),
        country: v['country']?.toString(),
        isActive: v['is_active'] as bool?,
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'state_id': stateId,
        'name': name,
        'code': code,
        'country': country,
        'is_active': isActive,
      });
}

class DistrictCreateRequest extends ApiRequest {
  const DistrictCreateRequest({
    required this.state,
    required this.name,
    this.isActive,
  });

  final int state;
  final String name;
  final bool? isActive;

  /// Builds the request from form values keyed by backend field name.
  factory DistrictCreateRequest.fromForm(Json v) => DistrictCreateRequest(
        state: asInt(v['state']),
        name: asString(v['name']),
        isActive: v['is_active'] as bool?,
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'state': state,
        'name': name,
        'is_active': isActive,
      });
}

class DistrictUpdateRequest extends ApiRequest {
  const DistrictUpdateRequest({
    required this.districtId,
    this.state,
    this.name,
    this.isActive,
  });

  final int districtId;
  final int? state;
  final String? name;
  final bool? isActive;

  /// Builds the request from form values keyed by backend field name.
  factory DistrictUpdateRequest.fromForm(Json v) => DistrictUpdateRequest(
        districtId: asInt(v['district_id']),
        state: asIntOrNull(v['state']),
        name: v['name']?.toString(),
        isActive: v['is_active'] as bool?,
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'district_id': districtId,
        'state': state,
        'name': name,
        'is_active': isActive,
      });
}

class TalukaCreateRequest extends ApiRequest {
  const TalukaCreateRequest({
    required this.district,
    required this.name,
    this.isActive,
  });

  final int district;
  final String name;
  final bool? isActive;

  /// Builds the request from form values keyed by backend field name.
  factory TalukaCreateRequest.fromForm(Json v) => TalukaCreateRequest(
        district: asInt(v['district']),
        name: asString(v['name']),
        isActive: v['is_active'] as bool?,
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'district': district,
        'name': name,
        'is_active': isActive,
      });
}

class TalukaUpdateRequest extends ApiRequest {
  const TalukaUpdateRequest({
    required this.talukaId,
    this.district,
    this.name,
    this.isActive,
  });

  final int talukaId;
  final int? district;
  final String? name;
  final bool? isActive;

  /// Builds the request from form values keyed by backend field name.
  factory TalukaUpdateRequest.fromForm(Json v) => TalukaUpdateRequest(
        talukaId: asInt(v['taluka_id']),
        district: asIntOrNull(v['district']),
        name: v['name']?.toString(),
        isActive: v['is_active'] as bool?,
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'taluka_id': talukaId,
        'district': district,
        'name': name,
        'is_active': isActive,
      });
}

class VillageCreateRequest extends ApiRequest {
  const VillageCreateRequest({
    required this.district,
    this.taluka,
    required this.name,
    this.pincode,
    this.isActive,
  });

  /// Villages can sit directly under a district (taluka empty).
  final int district;
  final int? taluka;
  final String name;
  final String? pincode;
  final bool? isActive;

  /// Builds the request from form values keyed by backend field name.
  factory VillageCreateRequest.fromForm(Json v) => VillageCreateRequest(
        district: asInt(v['district']),
        taluka: asIntOrNull(v['taluka']),
        name: asString(v['name']),
        pincode: v['pincode']?.toString(),
        isActive: v['is_active'] as bool?,
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'district': district,
        'taluka': taluka,
        'name': name,
        'pincode': pincode,
        'is_active': isActive,
      });
}

class VillageUpdateRequest extends ApiRequest {
  const VillageUpdateRequest({
    required this.villageId,
    this.district,
    this.taluka,
    this.name,
    this.pincode,
    this.isActive,
  });

  final int villageId;
  final int? district;
  final int? taluka;
  final String? name;
  final String? pincode;
  final bool? isActive;

  /// Builds the request from form values keyed by backend field name.
  factory VillageUpdateRequest.fromForm(Json v) => VillageUpdateRequest(
        villageId: asInt(v['village_id']),
        district: asIntOrNull(v['district']),
        taluka: asIntOrNull(v['taluka']),
        name: v['name']?.toString(),
        pincode: v['pincode']?.toString(),
        isActive: v['is_active'] as bool?,
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'village_id': villageId,
        'district': district,
        'taluka': taluka,
        'name': name,
        'pincode': pincode,
        'is_active': isActive,
      });
}
