// Request bodies. Keys match the backend serializers exactly.
import '../../utils/json.dart';
import 'api_request.dart';

class PaymentCreateRequest extends ApiRequest {
  const PaymentCreateRequest({
    this.careRequestId,
    this.subscriptionId,
    this.paymentMethod,
    this.notes,
  });

  final int? careRequestId;
  final int? subscriptionId;
  final String? paymentMethod;
  final String? notes;

  /// Builds the request from form values keyed by backend field name.
  factory PaymentCreateRequest.fromForm(Json v) => PaymentCreateRequest(
        careRequestId: asIntOrNull(v['care_request_id']),
        subscriptionId: asIntOrNull(v['subscription_id']),
        paymentMethod: v['payment_method']?.toString(),
        notes: v['notes']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'care_request_id': careRequestId,
        'subscription_id': subscriptionId,
        'payment_method': paymentMethod,
        'notes': notes,
      });
}

class PaymentVerifyRequest extends ApiRequest {
  const PaymentVerifyRequest({
    required this.paymentId,
    required this.status,
    this.verificationReference,
  });

  final int paymentId;
  final String status;
  final String? verificationReference;

  /// Builds the request from form values keyed by backend field name.
  factory PaymentVerifyRequest.fromForm(Json v) => PaymentVerifyRequest(
        paymentId: asInt(v['payment_id']),
        status: asString(v['status']),
        verificationReference: v['verification_reference']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'payment_id': paymentId,
        'status': status,
        'verification_reference': verificationReference,
      });
}

class PaymentRefundRequest extends ApiRequest {
  const PaymentRefundRequest({
    required this.paymentId,
    required this.refundReason,
  });

  final int paymentId;
  final String refundReason;

  /// Builds the request from form values keyed by backend field name.
  factory PaymentRefundRequest.fromForm(Json v) => PaymentRefundRequest(
        paymentId: asInt(v['payment_id']),
        refundReason: asString(v['refund_reason']),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'payment_id': paymentId,
        'refund_reason': refundReason,
      });
}

class PaymentRefundCompleteRequest extends ApiRequest {
  const PaymentRefundCompleteRequest({
    required this.paymentId,
    required this.refundReference,
  });

  final int paymentId;
  final String refundReference;

  /// Builds the request from form values keyed by backend field name.
  factory PaymentRefundCompleteRequest.fromForm(Json v) =>
      PaymentRefundCompleteRequest(
        paymentId: asInt(v['payment_id']),
        refundReference: asString(v['refund_reference']),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'payment_id': paymentId,
        'refund_reference': refundReference,
      });
}

class PaymentUpdateRequest extends ApiRequest {
  const PaymentUpdateRequest({
    required this.paymentId,
    required this.notes,
  });

  final int paymentId;
  final String notes;

  /// Builds the request from form values keyed by backend field name.
  factory PaymentUpdateRequest.fromForm(Json v) => PaymentUpdateRequest(
        paymentId: asInt(v['payment_id']),
        notes: asString(v['notes']),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'payment_id': paymentId,
        'notes': notes,
      });
}
