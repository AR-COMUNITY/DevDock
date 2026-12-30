import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Something that goes wrong with one request.
sealed class Fault {
  const Fault();

  /// Answers without asking the server.
  const factory Fault.status(
    int status, {
    Map<String, String> headers,
    String body,
  }) = StatusFault;

  /// The device cannot connect.
  const factory Fault.offline() = OfflineFault;

  /// No answer. With [applied] the server did handle the request.
  const factory Fault.hang({bool applied}) = HangFault;

  /// The connection breaks after sending.
  const factory Fault.dropped({bool applied}) = DroppedFault;
}

final class StatusFault extends Fault {
  const StatusFault(this.status, {this.headers = const {}, this.body = '{}'});

  final int status;
  final Map<String, String> headers;
  final String body;
}

final class OfflineFault extends Fault {
  const OfflineFault();
}

final class HangFault extends Fault {
  const HangFault({this.applied = false});

  final bool applied;
}

final class DroppedFault extends Fault {
  const DroppedFault({this.applied = false});

  final bool applied;
}

final class SentRequest {
  const SentRequest(this.method, this.uri, this.headers);

  final String method;
  final Uri uri;

  /// Names in lower case.
  final Map<String, String> headers;

  bool get isWrite => method != 'GET' && method != 'HEAD';
}

/// Sits between the transport and a fake server. Records every request and
/// lets tests break some of them.
class FaultInjector implements HttpClientAdapter {
  FaultInjector(this.server);

  final HttpClientAdapter server;
  final List<SentRequest> requests = [];

  /// Used up one per request.
  final Queue<Fault> next = Queue();

  /// Applies to every request while [next] is empty.
  Fault? always;

  /// Applies to every write. Reads keep working.
  Fault? onlyWrites;

  /// Changes the body of every answer of the server.
  String Function(String body)? rewrite;

  /// Repeats the first answer, with its headers, for every later request.
  bool repeatFirst = false;
  (String, int, Map<String, List<String>>)? _first;

  /// Holds every request until it completes.
  Future<void>? gate;

  int get writes => requests.where((r) => r.isWrite).length;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final request = SentRequest(options.method, options.uri, {
      for (final MapEntry(:key, :value) in options.headers.entries)
        key.toLowerCase(): '$value',
    });
    requests.add(request);
    await gate;
    final fault = request.isWrite && onlyWrites != null
        ? onlyWrites
        : next.isEmpty
        ? always
        : next.removeFirst();
    switch (fault) {
      case null:
        final response = await server.fetch(
          options,
          requestStream,
          cancelFuture,
        );
        final change = rewrite;
        if (repeatFirst) {
          final (body, status, headers) = _first ??= (
            await utf8.decodeStream(response.stream),
            response.statusCode,
            response.headers,
          );
          return ResponseBody.fromString(body, status, headers: headers);
        }
        if (change == null) return response;
        final body = await utf8.decodeStream(response.stream);
        return ResponseBody.fromString(
          change(body),
          response.statusCode,
          headers: response.headers,
        );
      case StatusFault(:final status, :final headers, :final body):
        return ResponseBody.fromString(
          body,
          status,
          headers: {
            for (final MapEntry(:key, :value) in headers.entries) key: [value],
          },
        );
      case OfflineFault():
        throw DioException.connectionError(
          requestOptions: options,
          reason: 'offline',
          error: const SocketException('offline'),
        );
      case HangFault(:final applied):
        if (applied) await server.fetch(options, requestStream, cancelFuture);
        return Completer<ResponseBody>().future;
      case DroppedFault(:final applied):
        if (applied) await server.fetch(options, requestStream, cancelFuture);
        throw const HttpException('Connection closed');
    }
  }

  @override
  void close({bool force = false}) => server.close(force: force);
}
