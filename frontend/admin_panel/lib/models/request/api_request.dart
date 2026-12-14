import '../../utils/json.dart';

/// Base class of every request body.
abstract class ApiRequest {
  const ApiRequest();

  Json toJson();

  /// Drops values that were not provided.
  static Json compact(Json source) => <String, dynamic>{
        for (final entry in source.entries)
          if (entry.value != null) entry.key: entry.value,
      };
}
