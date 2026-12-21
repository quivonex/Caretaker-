// Response models. Field names follow the backend serializers.
import '../../utils/json.dart';
import '../base_model.dart';

class PaymentModel extends BaseModel {
  const PaymentModel({
    required int id,
    required this.customer,
    required this.customerEmail,
    this.careRequest,
    this.careRequestId,
    this.subscription,
    this.subscriptionId,
    this.equipmentRequestId,
    this.purpose,
    this.customerName,
    this.caretakerNames = const [],
    this.invoiceId,
    required this.amount,
    this.paymentMethod,
    required this.status,
    this.transactionId,
    this.gatewayPaymentId,
    this.verificationReference,
    this.verifiedBy,
    this.verifiedByEmail,
    this.verifiedAt,
    this.refundReference,
    this.refundReason,
    this.notes,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    this.utrNumber,
    this.paymentScreenshot,
    this.paidToName,
    this.statusLabel,
    this.commission = const <String, dynamic>{},
  }) : super(id);

  final int customer;
  final String customerEmail;
  final int? careRequest;
  final int? careRequestId;
  final int? subscription;
  final int? subscriptionId;
  final int? equipmentRequestId;
  final String? purpose;
  final String? customerName;
  final List<String> caretakerNames;
  final int? invoiceId;
  final String amount;
  final String? paymentMethod;
  final String status;
  final String? transactionId;
  final String? gatewayPaymentId;
  final String? verificationReference;
  final int? verifiedBy;
  final String? verifiedByEmail;
  final String? verifiedAt;
  final String? refundReference;
  final String? refundReason;
  final String? notes;
  final bool isActive;
  final String createdAt;
  final String updatedAt;

  /// UPI payments to the caretaker admin.
  final String? utrNumber;
  final String? paymentScreenshot;
  final String? paidToName;
  final String? statusLabel;

  /// Commission this payment created: {id, percent, amount, status}.
  final Json commission;

  factory PaymentModel.fromJson(Json j) => PaymentModel(
        id: asInt(j['id']),
        customer: asInt(j['customer']),
        customerEmail: asString(j['customer_email']),
        careRequest: asIntOrNull(j['care_request']),
        careRequestId: asIntOrNull(j['care_request_id']),
        subscription: asIntOrNull(j['subscription']),
        subscriptionId: asIntOrNull(j['subscription_id']),
        equipmentRequestId: asIntOrNull(j['equipment_request_id']),
        purpose: asStringOrNull(j['purpose']),
        customerName: asStringOrNull(j['customer_name']),
        caretakerNames: [for (final x in (j['caretaker_names'] as List? ?? const [])) '$x'],
        invoiceId: asIntOrNull(j['invoice_id']),
        amount: asString(j['amount']),
        paymentMethod: asStringOrNull(j['payment_method']),
        status: asString(j['status']),
        transactionId: asStringOrNull(j['transaction_id']),
        gatewayPaymentId: asStringOrNull(j['gateway_payment_id']),
        verificationReference: asStringOrNull(j['verification_reference']),
        verifiedBy: asIntOrNull(j['verified_by']),
        verifiedByEmail: asStringOrNull(j['verified_by_email']),
        verifiedAt: asStringOrNull(j['verified_at']),
        refundReference: asStringOrNull(j['refund_reference']),
        refundReason: asStringOrNull(j['refund_reason']),
        notes: asStringOrNull(j['notes']),
        isActive: asBool(j['is_active']),
        createdAt: asString(j['created_at']),
        updatedAt: asString(j['updated_at']),
        utrNumber: asStringOrNull(j['utr_number']),
        paymentScreenshot: asStringOrNull(j['payment_screenshot']),
        paidToName: asStringOrNull(j['paid_to_name']),
        statusLabel: asStringOrNull(j['status_label']),
        commission: asJson(j['commission']),
      );
}
