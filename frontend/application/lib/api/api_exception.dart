/// Single error type thrown by [ApiService].
class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.statusCode,
    this.fieldErrors = const <String, String>{},
  });

  final String message;
  final int? statusCode;

  /// Backend validation errors keyed by field name.
  final Map<String, String> fieldErrors;

  bool get isNotFound => statusCode == 404;
  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;

  /// Builds an exception from any of the backend error shapes.
  factory ApiException.fromResponse(int status, dynamic body) {
    if (body is Map) {
      final fields = <String, String>{};
      final general = <String>[];
      final errors = body['errors'];
      if (errors is Map) {
        errors.forEach((key, value) {
          fields['$key'] = _flatten(value);
        });
      } else if (errors != null) {
        general.add(_flatten(errors));
      }
      var message = '';
      if (fields.isNotEmpty) {
        message = fields.entries
            .map((e) => e.key == 'non_field_errors'
                ? e.value
                : '${_pretty(e.key)}: ${e.value}')
            .join('\n');
      } else if (general.isNotEmpty) {
        message = general.join('\n');
      } else if (body['message'] != null) {
        message = '${body['message']}';
      } else if (body['detail'] != null) {
        message = '${body['detail']}';
      }
      if (message.isEmpty) message = _defaultMessage(status);
      return ApiException(message, statusCode: status, fieldErrors: fields);
    }
    return ApiException(_defaultMessage(status), statusCode: status);
  }

  static String _flatten(dynamic value) {
    if (value is List) return value.map(_flatten).join(' ');
    if (value is Map) return value.values.map(_flatten).join(' ');
    return '$value';
  }

  static String _pretty(String key) {
    final text = key.replaceAll('_', ' ');
    return text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
  }

  static String _defaultMessage(int status) {
    switch (status) {
      case 400:
        return 'Invalid request. Check the details (and ALLOWED_HOSTS on the server).';
      case 401:
        return 'Your session is not valid. Please sign in again.';
      case 403:
        return 'You do not have permission to do this.';
      case 404:
        return 'The requested record was not found.';
      case 405:
        return 'This action is not allowed by the server.';
      case 409:
        return 'A similar request or booking already exists.';
      case 500:
        return 'The server could not complete this request (error 500).';
      default:
        return 'Request failed (error $status).';
    }
  }
}
