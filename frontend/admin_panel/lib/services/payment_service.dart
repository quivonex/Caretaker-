import '../api/api_endpoints.dart';
import '../models/payments/payment_model.dart';
import '../models/request/payment_requests.dart';
import 'base_service.dart';

class PaymentService extends BaseService {
  const PaymentService(super.api);

  Future<String> create(PaymentCreateRequest request) =>
      send(Endpoints.paymentsCreate, request.toJson());

  Future<List<PaymentModel>> mine() =>
      fetchList(Endpoints.paymentsMyList, PaymentModel.fromJson);

  Future<List<PaymentModel>> all() =>
      fetchList(Endpoints.paymentsAllList, PaymentModel.fromJson);

  Future<String> verify(PaymentVerifyRequest request) =>
      send(Endpoints.paymentsVerify, request.toJson());

  Future<String> refund(PaymentRefundRequest request) =>
      send(Endpoints.paymentsRefund, request.toJson());

  Future<String> refundComplete(PaymentRefundCompleteRequest request) =>
      send(Endpoints.paymentsRefundComplete, request.toJson());

  Future<String> updateNotes(PaymentUpdateRequest request) =>
      send(Endpoints.paymentsUpdate, request.toJson());

  Future<String> delete(int id) =>
      send(Endpoints.paymentsDelete, <String, dynamic>{'payment_id': id});

  Future<List<PaymentModel>> byStatus(String status) =>
      fetchList(Endpoints.paymentsFilterStatus, PaymentModel.fromJson, data: <String, dynamic>{'status': status});

  Future<List<PaymentModel>> byDate(String date) =>
      fetchList(Endpoints.paymentsFilterDate, PaymentModel.fromJson, data: <String, dynamic>{'payment_date': date});
}
