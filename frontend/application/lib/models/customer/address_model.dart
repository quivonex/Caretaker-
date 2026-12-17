// Response models. Field names follow the backend serializers.
import '../../utils/json.dart';
import '../base_model.dart';

class AddressModel extends BaseModel {
  const AddressModel({
    required int id,
    required this.fullName,
    required this.phone,
    required this.addressLine1,
    this.addressLine2,
    this.landmark,
    required this.city,
    required this.state,
    required this.pincode,
    this.addressType,
    required this.isDefault,
    required this.createdAt,
    required this.updatedAt,
  }) : super(id);

  final String fullName;
  final String phone;
  final String addressLine1;
  final String? addressLine2;
  final String? landmark;
  final String city;
  final String state;
  final String pincode;
  final String? addressType;
  final bool isDefault;
  final String createdAt;
  final String updatedAt;

  factory AddressModel.fromJson(Json j) => AddressModel(
        id: asInt(j['id']),
        fullName: asString(j['full_name']),
        phone: asString(j['phone']),
        addressLine1: asString(j['address_line_1']),
        addressLine2: asStringOrNull(j['address_line_2']),
        landmark: asStringOrNull(j['landmark']),
        city: asString(j['city']),
        state: asString(j['state']),
        pincode: asString(j['pincode']),
        addressType: asStringOrNull(j['address_type']),
        isDefault: asBool(j['is_default']),
        createdAt: asString(j['created_at']),
        updatedAt: asString(j['updated_at']),
      );
}
