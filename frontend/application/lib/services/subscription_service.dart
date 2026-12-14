import '../api/api_endpoints.dart';
import '../models/subscriptions/subscription_models.dart';
import '../models/request/subscription_requests.dart';
import 'base_service.dart';

class SubscriptionService extends BaseService {
  const SubscriptionService(super.api);

  Future<List<PlanModel>> plans() =>
      fetchList(Endpoints.subscriptionsPlansList, PlanModel.fromJson);

  Future<String> createPlan(PlanCreateRequest request) =>
      send(Endpoints.subscriptionsPlansCreate, request.toJson());

  Future<String> updatePlan(PlanUpdateRequest request) =>
      send(Endpoints.subscriptionsPlansUpdate, request.toJson());

  Future<String> deletePlan(int id) =>
      send(Endpoints.subscriptionsPlansDelete, <String, dynamic>{'plan_id': id});

  Future<String> subscribe(SubscribeRequest request) =>
      send(Endpoints.subscriptionsSubscribe, request.toJson());

  /// Creates (or reuses) the pending subscription for [planId] so it can
  /// be paid straight away.
  Future<SubscriptionModel> buy(int planId) => fetchOne(
      Endpoints.subscriptionsSubscribe, SubscriptionModel.fromJson,
      data: <String, dynamic>{'plan': planId});

  Future<List<SubscriptionModel>> mine() =>
      fetchList(Endpoints.subscriptionsMyList, SubscriptionModel.fromJson);

  Future<List<SubscriptionModel>> all() =>
      fetchList(Endpoints.subscriptionsAllList, SubscriptionModel.fromJson);

  Future<String> cancel(int id) =>
      send(Endpoints.subscriptionsCancel, <String, dynamic>{'subscription_id': id});

  Future<List<SubscriptionModel>> byStatus(String status) =>
      fetchList(Endpoints.subscriptionsFilterStatus, SubscriptionModel.fromJson, data: <String, dynamic>{'status': status});
}
