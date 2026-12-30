import 'package:devdock_core/devdock_core.dart';

/// A JSON object from a provider. Unknown fields are ignored, and a value of
/// the wrong type counts as missing.
extension type const Json._(Map<String, Object?> _fields) {
  /// Throws when [value] is not an object.
  factory Json(Object? value) => value is Map<String, Object?>
      ? Json._(value)
      : throw const ProviderFailure(ProviderErrorKind.invalidResponse);

  /// The objects of a required list. Throws when [value] is not a list, so a
  /// changed response is never mistaken for an empty one.
  static List<Json> listOf(Object? value) => value is List<Object?>
      ? [for (final item in value) Json(item)]
      : throw const ProviderFailure(ProviderErrorKind.invalidResponse);

  Object? operator [](String key) => _fields[key];

  /// A required ID, given as text or as a number.
  String id(String key) => switch (_fields[key]) {
    final String value when value.isNotEmpty => value,
    final int value => '$value',
    _ => throw const ProviderFailure(ProviderErrorKind.invalidResponse),
  };

  String? text(String key) => switch (_fields[key]) {
    final String value => value,
    _ => null,
  };

  bool? flag(String key) => switch (_fields[key]) {
    final bool value => value,
    _ => null,
  };

  int? integer(String key) => switch (_fields[key]) {
    final int value => value,
    _ => null,
  };

  /// ISO 8601, always returned in UTC.
  DateTime? time(String key) => DateTime.tryParse(text(key) ?? '')?.toUtc();
}
