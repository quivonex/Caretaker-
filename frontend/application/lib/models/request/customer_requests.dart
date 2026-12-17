// Request bodies. Keys match the backend serializers exactly.
import '../../utils/json.dart';
import 'api_request.dart';

class AddressCreateRequest extends ApiRequest {
  const AddressCreateRequest({
    required this.fullName,
    required this.phone,
    required this.addressLine1,
    this.addressLine2,
    this.landmark,
    required this.city,
    required this.state,
    required this.pincode,
    this.addressType,
    this.isDefault,
  });

  final String fullName;
  final String phone;
  final String addressLine1;
  final String? addressLine2;
  final String? landmark;
  final String city;
  final String state;
  final String pincode;
  final String? addressType;
  final bool? isDefault;

  /// Builds the request from form values keyed by backend field name.
  factory AddressCreateRequest.fromForm(Json v) => AddressCreateRequest(
        fullName: asString(v['full_name']),
        phone: asString(v['phone']),
        addressLine1: asString(v['address_line_1']),
        addressLine2: v['address_line_2']?.toString(),
        landmark: v['landmark']?.toString(),
        city: asString(v['city']),
        state: asString(v['state']),
        pincode: asString(v['pincode']),
        addressType: v['address_type']?.toString(),
        isDefault: v['is_default'] as bool?,
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'full_name': fullName,
        'phone': phone,
        'address_line_1': addressLine1,
        'address_line_2': addressLine2,
        'landmark': landmark,
        'city': city,
        'state': state,
        'pincode': pincode,
        'address_type': addressType,
        'is_default': isDefault,
      });
}

class AddressUpdateRequest extends ApiRequest {
  const AddressUpdateRequest({
    required this.addressId,
    this.fullName,
    this.phone,
    this.addressLine1,
    this.addressLine2,
    this.landmark,
    this.city,
    this.state,
    this.pincode,
    this.addressType,
    this.isDefault,
  });

  final int addressId;
  final String? fullName;
  final String? phone;
  final String? addressLine1;
  final String? addressLine2;
  final String? landmark;
  final String? city;
  final String? state;
  final String? pincode;
  final String? addressType;
  final bool? isDefault;

  /// Builds the request from form values keyed by backend field name.
  factory AddressUpdateRequest.fromForm(Json v) => AddressUpdateRequest(
        addressId: asInt(v['address_id']),
        fullName: v['full_name']?.toString(),
        phone: v['phone']?.toString(),
        addressLine1: v['address_line_1']?.toString(),
        addressLine2: v['address_line_2']?.toString(),
        landmark: v['landmark']?.toString(),
        city: v['city']?.toString(),
        state: v['state']?.toString(),
        pincode: v['pincode']?.toString(),
        addressType: v['address_type']?.toString(),
        isDefault: v['is_default'] as bool?,
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'address_id': addressId,
        'full_name': fullName,
        'phone': phone,
        'address_line_1': addressLine1,
        'address_line_2': addressLine2,
        'landmark': landmark,
        'city': city,
        'state': state,
        'pincode': pincode,
        'address_type': addressType,
        'is_default': isDefault,
      });
}
