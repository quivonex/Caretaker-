import '../api/api_endpoints.dart';
import '../api/api_exception.dart';
import '../models/payments/commission_models.dart';
import '../models/payments/razorpay_order.dart';
import '../utils/json.dart';
import 'base_service.dart';

/// Commission the caretaker admin pays the super admin (through Razorpay).
class CommissionService extends BaseService {
  const CommissionService(super.api);

  Future<CommissionSettings> settings() async {
    try {
      return await fetchOne(
          Endpoints.commissionSettings, CommissionSettings.fromJson);
    } on ApiException catch (e) {
      if (e.isNotFound) return const CommissionSettings();
      rethrow;
    }
  }

  /// Caretaker admin: commissions owed and paid.
  Future<List<CommissionEntry>> due() async {
    try {
      return await fetchList(Endpoints.commissionDue, CommissionEntry.fromJson);
    } on ApiException catch (e) {
      if (e.isNotFound) return const [];
      rethrow;
    }
  }

  Future<RazorpayOrder> createOrder(List<int> ids) => fetchOne(
      Endpoints.commissionRazorpayCreateOrder, RazorpayOrder.fromJson,
      data: <String, dynamic>{'commission_ids': ids});

  Future<String> verify(
          {required String orderId,
          required String paymentId,
          required String signature}) =>
      send(Endpoints.commissionRazorpayVerify, <String, dynamic>{
        'razorpay_order_id': orderId,
        'razorpay_payment_id': paymentId,
        'razorpay_signature': signature,
      });

  Future<String> updateSettings(Json values) =>
      send(Endpoints.commissionSettingsUpdate, values);
}
