import '../api/api_endpoints.dart';
import '../models/payouts/payout_model.dart';
import '../utils/json.dart';
import 'base_service.dart';

/// Caretaker payouts: what the agency owes / paid the caretaker.
class PayoutService extends BaseService {
  const PayoutService(super.api);

  PayoutSummary _summary(Json raw) {
    final s = asJson(raw['summary']);
    return PayoutSummary(
      pendingAmount: asString(s['pending_amount'], '0.00'),
      paidAmount: asString(s['paid_amount'], '0.00'),
      pendingCount: asInt(s['pending_count']),
      paidCount: asInt(s['paid_count']),
      items: asJsonList(raw['data']).map(PayoutModel.fromJson).toList(),
    );
  }

  /// Caretaker: own payouts with pending / paid totals.
  Future<PayoutSummary> mine() async =>
      _summary((await api.call(Endpoints.payoutsMy)).raw);

  /// Admin: every payout (optionally one status).
  Future<PayoutSummary> all({String? status}) async => _summary((await api.call(
          Endpoints.payoutsAll,
          data: <String, dynamic>{if (status != null) 'status': status}))
      .raw);

  Future<String> create(
          {required int caretakerUserId,
          required Object amount,
          String? description}) =>
      send(Endpoints.payoutsCreate, <String, dynamic>{
        'caretaker_id': caretakerUserId,
        'amount': '$amount',
        if (description != null) 'description': description,
      });

  Future<String> markPaid(int id, {required String reference, Object? amount}) =>
      send(Endpoints.payoutsUpdate, <String, dynamic>{
        'payout_id': id,
        'status': 'PAID',
        'payment_reference': reference,
        if (amount != null && '$amount'.isNotEmpty) 'amount': '$amount',
      });

  Future<String> cancel(int id) => send(Endpoints.payoutsUpdate,
      <String, dynamic>{'payout_id': id, 'status': 'CANCELLED'});
}
