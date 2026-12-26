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
    this.rawFacilities = const [],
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

  /// Keeps the raw facilities as received from backend (maps or strings),
  /// preserving rate and unit objects when sending back.
  final List<dynamic> rawFacilities;

  final String? dailyRate;
  final String? monthlyRate;
  final String description;

  /// The caretaker admin's UPI. Customers pay here for home and center care.
  final String upiId;

  /// Uploaded QR image (path), shown instead of a generated one.
  final String? upiQr;
  final String adminName;
  final bool isActive;

  static String formatFacilityItem(dynamic x) {
    if (x == null) return '';
    Map<String, dynamic>? map;
    if (x is Map) {
      map = x.cast<String, dynamic>();
    } else if (x is String && x.trim().startsWith('{') && x.trim().endsWith('}')) {
      final s = x.trim();
      try {
        final decoded = jsonDecode(s);
        if (decoded is Map) map = decoded.cast<String, dynamic>();
      } catch (_) {
        final nameM = RegExp(r'name:\s*([^,}]+)').firstMatch(s);
        final rateM = RegExp(r'rate:\s*([^,}]+)').firstMatch(s);
        final unitM = RegExp(r'unit:\s*([^,}]+)').firstMatch(s);
        if (nameM != null) {
          map = {
            'name': nameM.group(1)?.trim(),
            if (rateM != null) 'rate': rateM.group(1)?.trim(),
            if (unitM != null) 'unit': unitM.group(1)?.trim(),
          };
        }
      }
    }

    if (map != null) {
      final name = map['name']?.toString().trim() ?? '';
      final rate = map['rate']?.toString().trim();
      final unit = map['unit']?.toString().trim();
      if (name.isNotEmpty) {
        if (rate != null && rate.isNotEmpty) {
          final rateStr =
              rate.startsWith('₹') || rate.toLowerCase().startsWith('rs')
                  ? rate
                  : '₹$rate';
          if (unit != null && unit.isNotEmpty) {
            final unitLower = unit.toLowerCase();
            final formattedUnit = unitLower == 'day'
                ? 'per day'
                : unitLower == 'month'
                    ? 'per month'
                    : unitLower.startsWith('per')
                        ? unitLower
                        : 'per $unitLower';
            return '$name - $rateStr $formattedUnit';
          }
          return '$name - $rateStr';
        }
        return name;
      }
    }

    return '$x';
  }

  static List<dynamic> _rawFacilities(dynamic v) {
    if (v is List) return v;
    if (v is String && v.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(v);
        if (decoded is List) return decoded;
      } catch (_) {}
      return [
        for (final x in v.split(RegExp(r'[,\n]')))
          if (x.trim().isNotEmpty) x.trim()
      ];
    }
    return const [];
  }

  static List<String> _facilities(dynamic v) {
    final raw = _rawFacilities(v);
    return [for (final x in raw) formatFacilityItem(x)];
  }

  factory CareCenterModel.fromJson(Json j) => CareCenterModel(
        id: asIntOrNull(j['id']),
        hasCenter: asBool(j['has_center']),
        name: asString(j['name']),
        address: asString(j['address']),
        phone: asString(j['phone']),
        facilities: _facilities(j['facilities']),
        rawFacilities: _rawFacilities(j['facilities']),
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
