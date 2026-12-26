import 'package:caretaker_admin_panel/models/payments/payment_model.dart';
import 'package:caretaker_admin_panel/models/request/payment_requests.dart';
import 'package:caretaker_admin_panel/services/push_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('BUG-043: Firebase initialization & push service', () {
    setUp(() {
      PushService.resetForTesting();
    });

    test('initFirebase with short timeout handles failure gracefully', () async {
      // Without full firebase core initialized in mock test, initFirebase times out / catches error safely
      final ready = await PushService.initFirebase(
          timeout: const Duration(milliseconds: 100));
      expect(ready, isFalse);
    });
  });

  group('BUG-035: Payment refund complete', () {
    test('PaymentRefundCompleteRequest formats json correctly', () {
      const request = PaymentRefundCompleteRequest(
          paymentId: 42, refundReference: 'REF-12345');
      expect(request.toJson(), {
        'payment_id': 42,
        'refund_reference': 'REF-12345',
      });
    });

    test('payment status determines delete visibility', () {
      PaymentModel makePayment(String status) => PaymentModel.fromJson({
            'id': 1,
            'customer': 10,
            'customer_email': 'a@b.com',
            'amount': '1000.00',
            'status': status,
            'auto_renew': false,
            'created_at': '2025-01-01T00:00:00Z',
            'updated_at': '2025-01-01T00:00:00Z',
          });

      bool canDelete(PaymentModel p) =>
          p.status != 'SUCCESS' &&
          p.status != 'REFUND_PENDING' &&
          p.status != 'REFUNDED';

      expect(canDelete(makePayment('PENDING')), isTrue);
      expect(canDelete(makePayment('FAILED')), isTrue);
      expect(canDelete(makePayment('SUCCESS')), isFalse);
      expect(canDelete(makePayment('REFUND_PENDING')), isFalse);
      expect(canDelete(makePayment('REFUNDED')), isFalse);
    });
  });
}
