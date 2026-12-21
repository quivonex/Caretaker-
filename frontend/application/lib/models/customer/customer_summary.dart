import '../../utils/json.dart';
import '../base_model.dart';

/// A registered customer as seen by administrators
/// (POST /api/customers/admin/list/).
class CustomerSummary extends BaseModel {
  CustomerSummary({
    required int userId,
    required this.email,
    this.fullName = '',
    this.phone = '',
    this.isActive = true,
    this.isVerified = false,
    this.dateJoined,
    this.lastLogin,
    this.address,
    this.city,
    this.patients = 0,
    this.addresses = 0,
    this.careRequests = 0,
    this.equipmentRequests = 0,
    this.complaints = 0,
    this.subscriptions = 0,
    this.payments = 0,
    this.totalPaid = '0.00',
  }) : super(userId);

  factory CustomerSummary.fromJson(Json j) {
    final address = asJson(j['default_address']);
    return CustomerSummary(
      userId: asInt(j['id'] ?? j['user_id']),
      email: asString(j['email']),
      fullName: asString(j['full_name']).trim(),
      phone: asString(j['phone']),
      isActive: j['is_active'] != false,
      isVerified: asBool(j['is_verified']),
      dateJoined: asStringOrNull(j['date_joined']),
      lastLogin: asStringOrNull(j['last_login']),
      address: asStringOrNull(address['text']),
      city: asStringOrNull(address['city']),
      patients: asInt(j['patients_count']),
      addresses: asInt(j['addresses_count']),
      careRequests: asInt(j['care_requests_count']),
      equipmentRequests: asInt(j['equipment_requests_count']),
      complaints: asInt(j['complaints_count']),
      subscriptions: asInt(j['subscriptions_count']),
      payments: asInt(j['payments_count']),
      totalPaid: asString(j['total_paid'], '0.00'),
    );
  }

  final String email;
  final String fullName;
  final String phone;
  final bool isActive;
  final bool isVerified;
  final String? dateJoined;
  final String? lastLogin;
  final String? address;
  final String? city;
  int patients;
  int addresses;
  int careRequests;
  int equipmentRequests;
  int complaints;
  int subscriptions;
  int payments;
  final String totalPaid;

  String get displayName => fullName.isNotEmpty ? fullName : email;
}

/// Everything about one customer (POST /api/customers/admin/detail/).
class CustomerDetail {
  CustomerDetail({
    required this.summary,
    required this.addresses,
    required this.patients,
    required this.careRequests,
    required this.equipmentRequests,
    required this.payments,
    required this.complaints,
    required this.subscriptions,
  });

  factory CustomerDetail.fromJson(Json j) => CustomerDetail(
        summary: CustomerSummary.fromJson(j),
        addresses: asJsonList(j['addresses']),
        patients: asJsonList(j['patients']),
        careRequests: asJsonList(j['care_requests']),
        equipmentRequests: asJsonList(j['equipment_requests']),
        payments: asJsonList(j['payments']),
        complaints: asJsonList(j['complaints']),
        subscriptions: asJsonList(j['subscriptions']),
      );

  final CustomerSummary summary;
  final List<Json> addresses;
  final List<Json> patients;
  final List<Json> careRequests;
  final List<Json> equipmentRequests;
  final List<Json> payments;
  final List<Json> complaints;
  final List<Json> subscriptions;
}
