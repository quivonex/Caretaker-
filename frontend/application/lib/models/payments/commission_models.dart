// Response models. Field names follow the backend serializers.
import '../../utils/json.dart';
import '../base_model.dart';

/// Commission percentages the super admin sets.
class CommissionSettings {
  const CommissionSettings({
    this.carePercent = '2',
    this.sellPercent = '2',
    this.rentPercent = '2',
  });

  final String carePercent;
  final String sellPercent;
  final String rentPercent;

  factory CommissionSettings.fromJson(Json j) => CommissionSettings(
        carePercent: asString(j['care_commission_percent'], '2'),
        sellPercent: asString(j['equipment_sell_commission_percent'], '2'),
        rentPercent: asString(j['equipment_rent_commission_percent'], '2'),
      );
}

/// One commission the caretaker admin owes the super admin.
class CommissionEntry extends BaseModel {
  const CommissionEntry({
    required int id,
    required this.source,
    this.reference = '',
    this.adminName = '',
    this.baseAmount,
    this.percent,
    this.amount,
    required this.status,
    this.statusLabel,
    this.paidAt,
    this.createdAt,
    this.customerName,
    this.sourceLabelRaw,
  }) : super(id);

  final String? customerName;
  final String? sourceLabelRaw;

  /// CARE | EQUIPMENT_SELL | EQUIPMENT_RENT.
  final String source;
  final String reference;
  final String adminName;
  final String? baseAmount;
  final String? percent;
  final String? amount;

  /// DUE | PAID | WAIVED.
  final String status;
  final String? statusLabel;
  final String? paidAt;
  final String? createdAt;

  bool get isDue => status == 'DUE';

  String get sourceLabel => switch (source) {
        _ when (sourceLabelRaw ?? '').isNotEmpty => sourceLabelRaw!,
        'CARE' => 'Patient care',
        'EQUIPMENT_SELL' => 'Instrument sold',
        'EQUIPMENT_RENT' => 'Instrument rented',
        _ => source,
      };

  factory CommissionEntry.fromJson(Json j) => CommissionEntry(
        id: asInt(j['id']),
        source: asString(j['source']),
        reference: asString(j['reference']),
        adminName: asString(j['payer_name'], asString(j['admin_name'])),
        baseAmount: asStringOrNull(j['base_amount']),
        percent: asStringOrNull(j['percent']),
        amount: asStringOrNull(j['amount']),
        status: asString(j['status'], 'DUE'),
        customerName: asStringOrNull(j['customer_name']),
        sourceLabelRaw: asStringOrNull(j['source_label']),
        statusLabel: asStringOrNull(j['status_label']),
        paidAt: asStringOrNull(j['paid_at']),
        createdAt: asStringOrNull(j['created_at']),
      );
}

/// Where the customer pays: the caretaker admin's UPI.
class PayeeInfo {
  const PayeeInfo({
    required this.payeeName,
    required this.upiId,
    this.upiQr,
    this.amount,
    this.upiLink,
    this.paymentStatus,
    this.amountPaid,
    this.amountPending,
    this.note,
  });

  final String payeeName;
  final String upiId;
  final String? upiQr;
  final String? amount;

  /// Ready upi://pay link from the server (rendered as a QR).
  final String? upiLink;
  final String? paymentStatus;
  final String? amountPaid;
  final String? amountPending;
  final String? note;

  factory PayeeInfo.fromJson(Json j) => PayeeInfo(
        payeeName: asString(j['payee_name'], 'Caretaker admin'),
        upiId: asString(j['upi_id']),
        upiQr: asStringOrNull(j['upi_qr']),
        amount: asStringOrNull(j['amount_due_now']) ?? asStringOrNull(j['amount']),
        upiLink: asStringOrNull(j['upi_link']),
        paymentStatus: asStringOrNull(j['payment_status']),
        amountPaid: asStringOrNull(j['amount_paid']),
        amountPending: asStringOrNull(j['amount_pending_verification']),
        note: asStringOrNull(j['note']),
      );
}
