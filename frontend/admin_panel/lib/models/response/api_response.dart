import '../../utils/json.dart';

/// Wrapper around a successful backend response body.
class ApiResponse {
  const ApiResponse(this.raw);

  final Json raw;

  String? get message => asStringOrNull(raw['message']);
  int? get count => asIntOrNull(raw['count']);
  Json get data => asJson(raw['data']);

  T object<T>(T Function(Json) parse) => parse(data);

  List<T> list<T>(T Function(Json) parse) =>
      asJsonList(raw['data']).map(parse).toList();
}
