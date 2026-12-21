// Response model. Field names follow the backend serializer
// (apps/equipment/serializers.py).
import '../../utils/json.dart';
import '../base_model.dart';

class EquipmentRequestModel extends BaseModel {
  const EquipmentRequestModel({
    required int id,
    required this.requestNumber,
    required this.customer,
    required this.customerEmail,
    this.customerName,
    this.patient,
    this.patientName,
    required this.address,
    this.addressDetails,
    required this.equipmentName,
    required this.quantity,
    required this.requestType,
    required this.requiredFrom,
    required this.durationDays,
    this.notes,
    required this.status,
    this.quotedAmount,
    this.adminNotes,
    this.handledByEmail,
    required this.createdAt,
    this.item,
    this.rentBasis,
    this.unitPrice,
    this.totalAmount,
    this.paymentStatus,
  }) : super(id);

  /// Catalog item, when ordered from the price list.
  final int? item;

  /// DAILY | MONTHLY for rent.
  final String? rentBasis;
  final String? unitPrice;
  final String? totalAmount;
  final String? paymentStatus;

  /// Price to pay: the admin's quote, else the catalog total.
  String? get payable => quotedAmount ?? totalAmount;

  final String requestNumber;
  final int customer;
  final String customerEmail;
  final String? customerName;
  final int? patient;
  final String? patientName;
  final int address;
  final String? addressDetails;
  final String equipmentName;
  final int quantity;
  final String requestType;
  final String requiredFrom;
  final int durationDays;
  final String? notes;
  final String status;
  final String? quotedAmount;
  final String? adminNotes;
  final String? handledByEmail;
  final String createdAt;

  /// The admin approved it and set a price, so the customer can pay.
  bool get canPay =>
      (status == 'APPROVED' || status == 'DELIVERED') &&
      payable != null &&
      (double.tryParse(payable!) ?? 0) > 0;

  factory EquipmentRequestModel.fromJson(Json j) => EquipmentRequestModel(
        id: asInt(j['id']),
        requestNumber: asString(j['request_number']),
        customer: asInt(j['customer']),
        customerEmail: asString(j['customer_email']),
        customerName: asStringOrNull(j['customer_name']),
        patient: asIntOrNull(j['patient']),
        patientName: asStringOrNull(j['patient_name']),
        address: asInt(j['address']),
        addressDetails: asStringOrNull(j['address_details']),
        equipmentName: asString(j['equipment_name']),
        quantity: asInt(j['quantity'], 1),
        requestType: asString(j['request_type'], 'RENT'),
        requiredFrom: asString(j['required_from']),
        durationDays: asInt(j['duration_days'], 1),
        notes: asStringOrNull(j['notes']),
        status: asString(j['status']),
        quotedAmount: asStringOrNull(j['quoted_amount']),
        adminNotes: asStringOrNull(j['admin_notes']),
        handledByEmail: asStringOrNull(j['handled_by_email']),
        createdAt: asString(j['created_at']),
        item: asIntOrNull(j['item']),
        rentBasis: asStringOrNull(j['rent_basis']),
        unitPrice: asStringOrNull(j['unit_price']),
        totalAmount: asStringOrNull(j['total_amount']),
        paymentStatus: asStringOrNull(j['payment_status']),
      );
}
