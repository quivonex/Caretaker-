// Response models. Field names follow the backend serializers.
import 'dart:convert';

import '../../utils/json.dart';

/// A caretaker admin's care center: whether they run one, its facilities,
/// rates and the UPI the customer pays to.
class CareCenterModel {
  const CareCenterModel({
    this.id,
    this.hasCenter = false,
    this.name = '',
    this.address = '',
    this.phone = '',
    this.facilities = const [],
    this.dailyRate,
    this.monthlyRate,
    this.description = '',
    this.upiId = '',
    this.upiQr,
    this.adminName = '',
    this.isActive = true,
  });

  final int? id;
  final bool hasCenter;
  final String name;
  final String address;
  final String phone;
  final List<String> facilities;
  final String? dailyRate;
  final String? monthlyRate;
  final String description;

  /// The caretaker admin's UPI. Customers pay here for home and center care.
  final String upiId;

  /// Uploaded QR image (path), shown instead of a generated one.
  final String? upiQr;
  final String adminName;
  final bool isActive;

  static List<String> _facilities(dynamic v) {
    if (v is List) return [for (final x in v) '$x'];
    if (v is String && v.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(v);
        if (decoded is List) return [for (final x in decoded) '$x'];
      } catch (_) {}
      return [
        for (final x in v.split(RegExp(r'[,\n]')))
          if (x.trim().isNotEmpty) x.trim()
      ];
    }
    return const [];
  }

  factory CareCenterModel.fromJson(Json j) => CareCenterModel(
        id: asIntOrNull(j['id']),
        hasCenter: asBool(j['has_center']),
        name: asString(j['name']),
        address: asString(j['address']),
        phone: asString(j['phone']),
        facilities: _facilities(j['facilities']),
        dailyRate: asStringOrNull(j['daily_rate']),
        monthlyRate: asStringOrNull(j['monthly_rate']),
        description: asString(j['description']),
        upiId: asString(j['upi_id']),
        upiQr: asStringOrNull(j['upi_qr']),
        adminName: asString(j['admin_name']),
        isActive: j['is_active'] == null || asBool(j['is_active']),
      );
}

/// Facilities a caretaker admin can tick for a center.
const centerFacilityChoices = <String>[
  'Bed and room',
  'Food (3 meals)',
  '24x7 nursing',
  'Doctor visits',
  'Physiotherapy',
  'Oxygen support',
  'Wheelchair',
  'AC room',
  'Laundry',
  'Ambulance on call',
  'CCTV',
  'Medicines given on time',
];
