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
  }) : super(id);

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
  });

  final String pendingAmount;
  final String paidAmount;
  final int pendingCount;
  final int paidCount;
  final List<PayoutModel> items;
}
