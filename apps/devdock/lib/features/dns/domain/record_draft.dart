import 'dart:io';

import 'package:devdock_provider_sdk/devdock_provider_sdk.dart';

/// What is typed into the record form. MX priorities are not covered yet.
final class RecordDraft {
  const RecordDraft({
    required this.type,
    required this.name,
    required this.content,
    required this.isProxied,
    required this.ttl,
  });

  RecordDraft.of(DnsRecord record)
    : type = record.type,
      name = record.name,
      content = record.content,
      isProxied = record.isProxied,
      ttl = record.ttl;

  static const empty = RecordDraft(
    type: 'A',
    name: '',
    content: '',
    isProxied: false,
    ttl: DnsRecord.automaticTtl,
  );

  static const types = ['A', 'AAAA', 'CNAME', 'MX', 'TXT', 'NS'];
  static const ttls = {
    DnsRecord.automaticTtl: 'Auto',
    300: '5 min',
    1800: '30 min',
    3600: '1 h',
    86400: '1 day',
  };

  final String type;
  final String name;
  final String content;
  final bool isProxied;
  final int ttl;

  static bool canProxy(String type) =>
      const {'A', 'AAAA', 'CNAME'}.contains(type);

  static String contentLabel(String type) => switch (type) {
    'A' => 'IPv4 address',
    'AAAA' => 'IPv6 address',
    'MX' => 'Mail server',
    'TXT' => 'Text',
    'NS' => 'Name server',
    _ => 'Target',
  };

  String? get nameError {
    final name = this.name.trim();
    if (name == '@') return null;
    return _isHost(name, allowWildcard: true)
        ? null
        : 'Use @ for the domain itself, or a name such as www.';
  }

  String? get contentError {
    final content = this.content.trim();
    final isValid = switch (type) {
      'A' => _isAddress(content, InternetAddressType.IPv4),
      'AAAA' => _isAddress(content, InternetAddressType.IPv6),
      'TXT' => content.isNotEmpty && content.length <= 2048,
      _ => content == '@' || (content.contains('.') && _isHost(content)),
    };
    if (isValid) return null;
    return switch (type) {
      'A' => 'Enter an IPv4 address such as 192.0.2.1.',
      'AAAA' => 'Enter an IPv6 address such as 2001:db8::1.',
      'TXT' => 'Enter 1 to 2048 characters.',
      _ => 'Enter a host name such as example.com.',
    };
  }

  /// The values to send, normalized.
  Map<String, String> get fields => DnsRecord(
    id: '',
    type: type,
    name: name.trim().toLowerCase(),
    content: type == 'TXT' ? content.trim() : content.trim().toLowerCase(),
    // A proxied record always has an automatic TTL.
    ttl: isProxied && canProxy(type) ? DnsRecord.automaticTtl : ttl,
    isProxied: isProxied && canProxy(type),
  ).fields;

  /// Only what differs from [record].
  Map<String, String> changesTo(DnsRecord record) {
    final before = record.fields;
    return {
      for (final MapEntry(:key, :value) in fields.entries)
        if (before[key] != value) key: value,
    };
  }

  static bool _isAddress(String text, InternetAddressType type) =>
      // Zone IDs such as fe80::1%eth0 mean nothing in DNS.
      !text.contains('%') && InternetAddress.tryParse(text)?.type == type;

  static bool _isHost(String text, {bool allowWildcard = false}) {
    final host = text.endsWith('.') ? text.substring(0, text.length - 1) : text;
    if (host.isEmpty || host.length > 253) return false;
    final labels = host.split('.');
    return labels.indexed.every(
      (entry) =>
          (allowWildcard && entry.$1 == 0 && entry.$2 == '*') ||
          _label.hasMatch(entry.$2),
    );
  }

  static final _label = RegExp(
    r'^[a-z0-9_](?:[a-z0-9_-]{0,61}[a-z0-9_])?$',
    caseSensitive: false,
  );
}
