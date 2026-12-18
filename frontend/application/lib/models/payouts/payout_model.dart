// Caretaker payouts (apps/caretakers/payouts.py).
import '../../utils/json.dart';
import '../base_model.dart';

class PayoutModel extends BaseModel {
  const PayoutModel({
    required int id,
    required this.caretaker,
    required this.caretakerEmail,
    this.caretakerName,
    this.assignment,
    this.careRequestId,
    this.patientName,
    required this.amount,
    this.description,
    required this.status,
    this.paymentReference,
    this.paidAt,
    required this.createdAt,
    this.requestedAt,
    this.paymentMethod,
    this.gatewayStatus,
    this.razorpayPayoutId,
    this.upiId,
    this.upiLink,
    this.bank = const <String, dynamic>{},
  }) : super(id);

  final String? requestedAt;
  final String? paymentMethod;
  final String? gatewayStatus;
  final String? razorpayPayoutId;

  /// Caretaker's UPI id and the upi://pay link for the QR code.
  final String? upiId;
  final String? upiLink;

  /// holder, bank_name, account_number, ifsc (empty when not added).
  final Json bank;

  bool get isRequested => status == 'PENDING' && requestedAt != null;

  final int caretaker;
  final String caretakerEmail;
  final String? caretakerName;
  final int? assignment;
  final int? careRequestId;
  final String? patientName;
  final String amount;
  final String? description;
  final String status;
  final String? paymentReference;
  final String? paidAt;
  final String createdAt;

  factory PayoutModel.fromJson(Json j) => PayoutModel(
        id: asInt(j['id']),
        caretaker: asInt(j['caretaker']),
        caretakerEmail: asString(j['caretaker_email']),
        caretakerName: asStringOrNull(j['caretaker_name']),
        assignment: asIntOrNull(j['assignment']),
        careRequestId: asIntOrNull(j['care_request_id']),
        patientName: asStringOrNull(j['patient_name']),
        amount: asString(j['amount'], '0'),
        description: asStringOrNull(j['description']),
        status: asString(j['status']),
        paymentReference: asStringOrNull(j['payment_reference']),
        paidAt: asStringOrNull(j['paid_at']),
        createdAt: asString(j['created_at']),
        requestedAt: asStringOrNull(j['requested_at']),
        paymentMethod: asStringOrNull(j['payment_method']),
        gatewayStatus: asStringOrNull(j['gateway_status']),
        razorpayPayoutId: asStringOrNull(j['razorpay_payout_id']),
        upiId: asStringOrNull(j['caretaker_upi_id']),
        upiLink: asStringOrNull(j['upi_link']),
        bank: asJson(j['caretaker_bank']),
      );
}

/// Admin: one caretaker's payment totals.
class CaretakerPayTotals {
  const CaretakerPayTotals({
    required this.caretaker,
    required this.name,
    required this.employeeCode,
    this.upiId,
    required this.hasBank,
    required this.pendingAmount,
    required this.paidAmount,
    required this.requestedAmount,
    required this.pendingCount,
    required this.paidCount,
    required this.requestedCount,
  });

  final int caretaker;
  final String name;
  final String employeeCode;
  final String? upiId;
  final bool hasBank;
  final String pendingAmount;
  final String paidAmount;
  final String requestedAmount;
  final int pendingCount;
  final int paidCount;
  final int requestedCount;

  factory CaretakerPayTotals.fromJson(Json j) => CaretakerPayTotals(
        caretaker: asInt(j['caretaker']),
        name: asString(j['caretaker_name']),
        employeeCode: asString(j['employee_code']),
        upiId: asStringOrNull(j['upi_id']),
        hasBank: asBool(j['has_bank']),
        pendingAmount: asString(j['pending_amount'], '0.00'),
        paidAmount: asString(j['paid_amount'], '0.00'),
        requestedAmount: asString(j['requested_amount'], '0.00'),
        pendingCount: asInt(j['pending_count']),
        paidCount: asInt(j['paid_count']),
        requestedCount: asInt(j['requested_count']),
      );
}

/// Totals shown at the top of the caretaker's Payments screen.
class PayoutSummary {
  const PayoutSummary({
    required this.pendingAmount,
    required this.paidAmount,
    required this.pendingCount,
    required this.paidCount,
    required this.items,
    this.requestedAmount = '0.00',
    this.requestedCount = 0,
  });

  final String requestedAmount;
  final int requestedCount;

  final String pendingAmount;
  final String paidAmount;
  final int pendingCount;
  final int paidCount;
  final List<PayoutModel> items;
}
