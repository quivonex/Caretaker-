import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../models/response/api_response.dart';
import '../storage/token_storage.dart';
import 'api_endpoints.dart';
import 'api_exception.dart';
import 'api_url.dart';
import 'upload_file.dart';

/// Reusable HTTP client: adds the JWT, refreshes it once on 401 and converts
/// every failure into an [ApiException].
class ApiService {
  ApiService({required this.tokenStore, Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: ApiUrl.apiBase,
              connectTimeout: AppConfig.connectTimeout,
              receiveTimeout: AppConfig.receiveTimeout,
              responseType: ResponseType.json,
              headers: <String, dynamic>{'Accept': 'application/json'},
              // Status codes are handled here, not by Dio.
              validateStatus: (_) => true,
            ));

  final TokenStore tokenStore;
  final Dio _dio;

  /// Called when the refresh token can no longer be used.
  void Function()? onSessionExpired;

  Future<bool>? _refreshing;

  Future<ApiResponse> call(
    ApiEndpoint endpoint, {
    Map<String, dynamic>? data,
    Map<String, dynamic>? query,
    UploadFile? file,
    String fileField = 'file',
  }) async {
    var token = endpoint.requiresAuth ? await tokenStore.readAccess() : null;
    var response =
        await _send(endpoint, token, data, query, file, fileField);

    if (response.statusCode == 401 && endpoint.requiresAuth) {
      // Another request may already have refreshed the token.
      final latest = await tokenStore.readAccess();
      final refreshed =
          (latest != null && latest != token) ? true : await _refresh();
      if (refreshed) {
        token = await tokenStore.readAccess();
        response =
            await _send(endpoint, token, data, query, file, fileField);
      }
      if (!refreshed || response.statusCode == 401) {
        await tokenStore.clear();
        onSessionExpired?.call();
        throw ApiException.fromResponse(401, response.data);
      }
    }

    final status = response.statusCode ?? 0;
    final body = response.data;
    if (status >= 200 && status < 300) {
      if (body is Map) {
        return ApiResponse(Map<String, dynamic>.from(body));
      }
      throw ApiException('Unexpected response from the server.',
          statusCode: status);
    }
    throw ApiException.fromResponse(status, body);
  }

  Future<Response<dynamic>> _send(
    ApiEndpoint endpoint,
    String? token,
    Map<String, dynamic>? data,
    Map<String, dynamic>? query,
    UploadFile? file,
    String fileField,
  ) async {
    // FormData can be sent only once, so it is rebuilt for every attempt.
    Object? payload;
    if (file != null) {
      final form = FormData();
      (data ?? <String, dynamic>{}).forEach((key, value) {
        if (value != null) form.fields.add(MapEntry(key, '$value'));
      });
      form.files.add(MapEntry(
        fileField,
        MultipartFile.fromBytes(file.bytes, filename: file.name),
      ));
      payload = form;
    } else if (endpoint.method != HttpMethod.get) {
      payload = data ?? <String, dynamic>{};
    }

    try {
      return await _dio.request<dynamic>(
        endpoint.path,
        data: payload,
        queryParameters: query,
        options: Options(
          method: endpoint.method.name.toUpperCase(),
          // For uploads Dio sets the multipart boundary itself.
          contentType: (file == null && payload != null)
              ? Headers.jsonContentType
              : null,
          headers: <String, dynamic>{
            if (token != null) 'Authorization': 'Bearer $token',
          },
        ),
      );
    } on DioException catch (error) {
      throw _network(error);
    }
  }

  Future<bool> _refresh() {
    return _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);
  }

  Future<bool> _doRefresh() async {
    final refresh = await tokenStore.readRefresh();
    if (refresh == null) return false;
    final response = await _send(Endpoints.accountsTokenRefresh, null,
        <String, dynamic>{'refresh': refresh}, null, null, 'file');
    final status = response.statusCode ?? 0;
    final body = response.data;
    if (status == 200 && body is Map && body['access'] != null) {
      // The backend rotates refresh tokens: keep the new one.
      await tokenStore.save(
        access: '${body['access']}',
        refresh: '${body['refresh'] ?? refresh}',
      );
      return true;
    }
    if (status == 400 || status == 401) return _refreshedElsewhere(refresh);
    // A temporary server problem must not log the user out.
    throw ApiException.fromResponse(status, body);
  }

  /// A refresh token works once. Two browser tabs share one login, so another
  /// tab may have used [refresh] a moment ago and be saving the new tokens.
  Future<bool> _refreshedElsewhere(String refresh) async {
    for (var i = 0; i < 5; i++) {
      final latest = await tokenStore.readRefresh();
      if (latest == null) return false;
      if (latest != refresh) return true;
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    return false;
  }

  ApiException _network(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const ApiException(
            'The server took too long to respond. Please try again.');
      default:
        return ApiException(
            'Cannot connect to the server at ${ApiUrl.baseUrl}. '
            'Check your network and that the backend is running.');
    }
  }
}
