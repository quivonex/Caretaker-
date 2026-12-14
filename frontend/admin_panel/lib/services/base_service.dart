import '../api/api_endpoints.dart';
import '../api/api_service.dart';
import '../utils/json.dart';

/// Shared helpers for the module services.
abstract class BaseService {
  const BaseService(this.api);

  final ApiService api;

  Future<List<T>> fetchList<T>(ApiEndpoint endpoint, T Function(Json) parse,
          {Json? data, Json? query}) async =>
      (await api.call(endpoint, data: data, query: query)).list(parse);

  Future<T> fetchOne<T>(ApiEndpoint endpoint, T Function(Json) parse,
          {Json? data, Json? query}) async =>
      (await api.call(endpoint, data: data, query: query)).object(parse);

  /// Runs an action and returns the backend message.
  Future<String> send(ApiEndpoint endpoint, [Json? data]) async =>
      (await api.call(endpoint, data: data)).message ?? 'Done';
}
