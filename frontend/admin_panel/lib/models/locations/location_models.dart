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

/// One village / post office. Several share a name, so show [label]
/// ("Pimpri (411018)") in lists. [taluka] is null for villages that sit
/// directly under a district.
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
    this.taluka,
    this.district,
    this.stateId,
    this.label = '',
    this.officeName,
    this.officeType,
    this.officeTypeLabel,
  }) : super(id);

  final String talukaName;
  final String districtName;
  final String stateName;
  final String name;
  final String? pincode;
  final bool isActive;
  final String createdAt;
  final String updatedAt;
  final int? taluka;
  final int? district;
  final int? stateId;
  final String label;
  final String? officeName;
  final String? officeType;
  final String? officeTypeLabel;

  /// "Pimpri (411018)", or the name when the server sends no label.
  String get display => label.isNotEmpty
      ? label
      : (pincode ?? '').isEmpty
          ? name
          : '$name ($pincode)';

  factory VillageModel.fromJson(Json j) => VillageModel(
        id: asInt(j['id']),
        talukaName: asString(j['taluka_name']),
        districtName: asString(j['district_name']),
        stateName: asString(j['state_name']),
        name: asString(j['name'] ?? j['village_name']),
        pincode: asStringOrNull(j['pincode']),
        isActive: j['is_active'] == null ? true : asBool(j['is_active']),
        createdAt: asString(j['created_at']),
        updatedAt: asString(j['updated_at']),
        taluka: asIntOrNull(j['taluka']),
        district: asIntOrNull(j['district']),
        stateId: asIntOrNull(j['state_id']),
        label: asString(j['label']),
        officeName: asStringOrNull(j['office_name']),
        officeType: asStringOrNull(j['office_type']),
        officeTypeLabel: asStringOrNull(j['office_type_label']),
      );
}

/// id + name pair from the pincode lookup.
class LookupPlace {
  const LookupPlace(this.id, this.name, {this.parentId});
  final int id;
  final String name;

  /// state_id of a district, district_id of a taluka.
  final int? parentId;

  static LookupPlace? maybe(dynamic raw, [String? parentKey]) {
    final j = asJson(raw);
    if (j['id'] == null) return null;
    return LookupPlace(asInt(j['id']), asString(j['name']),
        parentId: parentKey == null ? null : asIntOrNull(j[parentKey]));
  }

  static List<LookupPlace> list(dynamic raw, [String? parentKey]) => [
        for (final j in asJsonList(raw))
          if (j['id'] != null)
            LookupPlace(asInt(j['id']), asString(j['name']),
                parentId: parentKey == null ? null : asIntOrNull(j[parentKey])),
      ];
}

/// Answer of POST /locations/pincode/lookup/: the state, district and
/// taluka to pre-fill, every one the pincode touches, and its villages.
class PincodeLookup {
  const PincodeLookup({
    required this.pincode,
    this.state,
    this.district,
    this.taluka,
    this.states = const [],
    this.districts = const [],
    this.talukas = const [],
    this.villages = const [],
  });

  final String pincode;
  final LookupPlace? state;
  final LookupPlace? district;
  final LookupPlace? taluka;
  final List<LookupPlace> states;
  final List<LookupPlace> districts;
  final List<LookupPlace> talukas;
  final List<VillageModel> villages;

  /// True when the pincode crosses a district border and the user must pick.
  bool get manyDistricts => districts.length > 1;

  factory PincodeLookup.fromJson(Json j) => PincodeLookup(
        pincode: asString(j['pincode']),
        state: LookupPlace.maybe(j['state']),
        district: LookupPlace.maybe(j['district']),
        taluka: LookupPlace.maybe(j['taluka']),
        states: LookupPlace.list(j['states']),
        districts: LookupPlace.list(j['districts'], 'state_id'),
        talukas: LookupPlace.list(j['talukas'], 'district_id'),
        villages: [
          for (final v in asJsonList(j['villages'])) VillageModel.fromJson(v)
        ],
      );
}
