import 'package:caretaker_admin_panel/models/payments/payment_model.dart';
import 'package:caretaker_admin_panel/models/request/administrator_requests.dart';
import 'package:caretaker_admin_panel/models/request/payment_requests.dart';
import 'package:caretaker_admin_panel/models/request/service_requests.dart';
import 'package:caretaker_admin_panel/models/request/subscription_requests.dart';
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

  group('BUG-123: Concurrent admin editing & partial updates', () {
    test('ServiceUpdateRequest includes last_updated_at and only changed fields', () {
      final req = ServiceUpdateRequest.fromForm({
        'service_id': 10,
        'price': '600.00',
        'last_updated_at': '2025-01-01T10:00:00Z',
      });
      expect(req.toJson(), {
        'service_id': 10,
        'last_updated_at': '2025-01-01T10:00:00Z',
        'price': '600.00',
      });
    });

    test('PlanUpdateRequest includes last_updated_at and only changed fields', () {
      final req = PlanUpdateRequest.fromForm({
        'plan_id': 5,
        'name': 'Updated Premium',
        'last_updated_at': '2025-01-01T10:00:00Z',
      });
      expect(req.toJson(), {
        'plan_id': 5,
        'last_updated_at': '2025-01-01T10:00:00Z',
        'name': 'Updated Premium',
      });
    });

    test('AdministratorUpdateRequest includes last_updated_at and only changed fields', () {
      final req = AdministratorUpdateRequest.fromForm({
        'admin_id': 2,
        'phone': '9876543210',
        'last_updated_at': '2025-01-01T10:00:00Z',
      });
      expect(req.toJson(), {
        'admin_id': 2,
        'last_updated_at': '2025-01-01T10:00:00Z',
        'phone': '9876543210',
      });
    });
  });
}
