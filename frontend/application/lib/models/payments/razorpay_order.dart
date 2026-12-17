import '../../utils/json.dart';

/// Order returned by POST /payments/razorpay/create-order/.
/// Everything Razorpay Checkout needs comes from the server,
/// so the app never stores the Razorpay key.
class RazorpayOrder {
  const RazorpayOrder({
    required this.paymentId,
    required this.keyId,
    required this.orderId,
    required this.amount,
    required this.currency,
    required this.name,
    required this.description,
    required this.prefill,
  });

  /// Our Payment record id.
  final int paymentId;
  final String keyId;
  final String orderId;

  /// Amount in paise.
  final int amount;
  final String currency;
  final String name;
  final String description;
  final Json prefill;

  factory RazorpayOrder.fromJson(Json j) => RazorpayOrder(
        paymentId: asIntOrNull(j['payment_id']) ?? 0,
        keyId: asString(j['key_id']),
        orderId: asString(j['order_id']),
        amount: asIntOrNull(j['amount']) ?? 0,
        currency: asString(j['currency'], 'INR'),
        name: asString(j['name'], 'Caretaker'),
        description: asString(j['description']),
        prefill: asJson(j['prefill']),
      );

  /// Options for Razorpay Checkout's open().
  Json toCheckoutOptions() => <String, dynamic>{
        'key': keyId,
        'order_id': orderId,
        'amount': amount,
        'currency': currency,
        'name': name,
        'description': description,
        'prefill': prefill,
        'retry': <String, dynamic>{'enabled': true, 'max_count': 2},
      };
}
