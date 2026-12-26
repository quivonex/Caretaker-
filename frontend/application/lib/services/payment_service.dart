import '../api/api_endpoints.dart';
import '../api/api_exception.dart';
import '../api/upload_file.dart';
import '../models/payments/commission_models.dart';
import '../models/payments/payment_model.dart';
import '../models/payments/razorpay_order.dart';
import '../models/request/payment_requests.dart';
import 'base_service.dart';

class PaymentService extends BaseService {
  const PaymentService(super.api);

  Future<String> create(PaymentCreateRequest request) =>
      send(Endpoints.paymentsCreate, request.toJson());

  /// Starts an online payment. Pass a care request id or a subscription id.
  Future<RazorpayOrder> razorpayCreateOrder(
          {int? careRequestId, int? subscriptionId, int? equipmentRequestId}) =>
      fetchOne(Endpoints.paymentsRazorpayCreateOrder, RazorpayOrder.fromJson,
          data: <String, dynamic>{
            if (careRequestId != null) 'care_request_id': careRequestId,
            if (subscriptionId != null) 'subscription_id': subscriptionId,
            if (equipmentRequestId != null)
              'equipment_request_id': equipmentRequestId,
          });

  /// Sends Razorpay's result to the server, which checks the signature.
  Future<String> razorpayVerify(
          {required String orderId,
          required String paymentId,
          required String signature}) =>
      send(Endpoints.paymentsRazorpayVerify, <String, dynamic>{
        'razorpay_order_id': orderId,
        'razorpay_payment_id': paymentId,
        'razorpay_signature': signature,
      });

  Future<List<PaymentModel>> mine() =>
      fetchList(Endpoints.paymentsMyList, PaymentModel.fromJson);

  Future<List<PaymentModel>> all() =>
      fetchList(Endpoints.paymentsAllList, PaymentModel.fromJson);

  Future<String> verify(PaymentVerifyRequest request) =>
      send(Endpoints.paymentsVerify, request.toJson());

  Future<String> refund(PaymentRefundRequest request) =>
      send(Endpoints.paymentsRefund, request.toJson());

  Future<String> markRefundDone(
          {required int paymentId, required String refundReference}) =>
      send(Endpoints.paymentsRefundComplete, <String, dynamic>{
        'payment_id': paymentId,
        'refund_reference': refundReference,
      });

  Future<String> updateNotes(PaymentUpdateRequest request) =>
      send(Endpoints.paymentsUpdate, request.toJson());

  Future<String> delete(int id) =>
      send(Endpoints.paymentsDelete, <String, dynamic>{'payment_id': id});

  Future<List<PaymentModel>> byStatus(String status) =>
      fetchList(Endpoints.paymentsFilterStatus, PaymentModel.fromJson, data: <String, dynamic>{'status': status});

  Future<List<PaymentModel>> byDate(String date) =>
      fetchList(Endpoints.paymentsFilterDate, PaymentModel.fromJson, data: <String, dynamic>{'payment_date': date});

  // ---- Customer pays the caretaker admin by UPI QR (no Razorpay) ----

  /// The caretaker admin's UPI for a care or instrument request.
  /// Null when the backend has no payee yet.
  Future<PayeeInfo?> payee({int? careRequestId, int? equipmentRequestId}) async {
    try {
      return await fetchOne(Endpoints.paymentsPayee, PayeeInfo.fromJson,
          data: <String, dynamic>{
            if (careRequestId != null) 'care_request_id': careRequestId,
            if (equipmentRequestId != null)
              'equipment_request_id': equipmentRequestId,
          });
    } on ApiException catch (e) {
      if (e.isNotFound) return null;
      rethrow;
    }
  }

  /// Records a UPI payment with its UTR; the caretaker admin verifies it.
  Future<String> submitUpi({
    int? careRequestId,
    int? equipmentRequestId,
    required String amount,
    required String utr,
    UploadFile? screenshot,
  }) async =>
      (await api.call(Endpoints.paymentsUpiSubmit,
              data: <String, dynamic>{
                if (careRequestId != null) 'care_request': careRequestId,
                if (equipmentRequestId != null)
                  'equipment_request': equipmentRequestId,
                'amount': amount,
                'utr_number': utr,
                'payment_method': 'UPI',
              },
              file: screenshot,
              fileField: 'screenshot'))
          .message ??
      'Payment sent for verification';

  /// Caretaker admin: UPI payments customers made to me.
  Future<List<PaymentModel>> received({String? status}) async {
    try {
      return await fetchList(Endpoints.paymentsReceived, PaymentModel.fromJson,
          data: <String, dynamic>{if (status != null) 'status': status});
    } on ApiException catch (e) {
      if (e.isNotFound) return const [];
      rethrow;
    }
  }
}
