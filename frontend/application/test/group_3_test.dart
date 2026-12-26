import 'package:caretaker_mobile/api/api_endpoints.dart';
import 'package:caretaker_mobile/api/api_url.dart';
import 'package:caretaker_mobile/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BUG-117 Upload limit', () {
    test('AppConfig maxUploadBytes is 10 MB', () {
      expect(AppConfig.maxUploadBytes, 10 * 1024 * 1024);
    });
  });

  group('BUG-035 Refund complete endpoint', () {
    test('refund-complete endpoint is configured', () {
      expect(PaymentsUrls.refundComplete, '/payments/refund-complete/');
      expect(Endpoints.paymentsRefundComplete.path, '/payments/refund-complete/');
    });
  });
}
