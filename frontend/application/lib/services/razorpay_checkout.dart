import 'dart:async';

import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../api/api_exception.dart';
import '../models/payments/razorpay_order.dart';

/// What Razorpay Checkout returns after a successful payment.
class RazorpayResult {
  const RazorpayResult(this.orderId, this.paymentId, this.signature);

  final String orderId;
  final String paymentId;
  final String signature;
}

/// Opens Razorpay Checkout and waits for the result.
/// Throws [ApiException] when the payment fails or is cancelled.
class RazorpayCheckout {
  RazorpayCheckout._();

  static Future<RazorpayResult> pay(RazorpayOrder order) {
    final razorpay = Razorpay();
    final completer = Completer<RazorpayResult>();

    void finish(void Function() action) {
      if (completer.isCompleted) return;
      action();
      razorpay.clear();
    }

    razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, (PaymentSuccessResponse r) {
      finish(() => completer.complete(RazorpayResult(
            r.orderId ?? order.orderId,
            r.paymentId ?? '',
            r.signature ?? '',
          )));
    });

    razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, (PaymentFailureResponse r) {
      final cancelled = r.code == Razorpay.PAYMENT_CANCELLED;
      finish(() => completer.completeError(ApiException(cancelled
          ? 'Payment cancelled.'
          : (r.message?.isNotEmpty == true
              ? 'Payment failed: ${r.message}'
              : 'Payment failed. Please try again.'))));
    });

    razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, (ExternalWalletResponse r) {
      finish(() => completer.completeError(ApiException(
          'Payment with ${r.walletName ?? 'this wallet'} is not supported. '
          'Please choose another method.')));
    });

    try {
      razorpay.open(order.toCheckoutOptions());
    } catch (_) {
      finish(() => completer.completeError(
          const ApiException('Could not open the payment screen.')));
    }

    return completer.future;
  }
}
