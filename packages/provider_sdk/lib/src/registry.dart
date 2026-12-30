import 'dart:collection';

import 'package:devdock_provider_sdk/src/contracts.dart';

/// All adapters of this build, by provider ID.
class ProviderRegistry {
  ProviderRegistry([Iterable<ProviderAdapter> adapters = const []]) {
    for (final adapter in adapters) {
      if (_adapters.containsKey(adapter.providerId)) {
        throw ArgumentError('Duplicate provider ${adapter.providerId}');
      }
      _adapters[adapter.providerId] = adapter;
    }
  }

  final Map<String, ProviderAdapter> _adapters = {};

  late final Iterable<ProviderAdapter> all = UnmodifiableListView([
    ..._adapters.values,
  ]);

  /// Null when this build does not support the provider.
  ProviderAdapter? operator [](String providerId) => _adapters[providerId];
}
