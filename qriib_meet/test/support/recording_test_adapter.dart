import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Always handles requests locally; unexpected requests fail rather than use IO.
class RecordingTestAdapter implements HttpClientAdapter {
  RecordingTestAdapter(this.respond);

  final FutureOr<ResponseBody> Function(RequestOptions) respond;
  final requests = <RequestOptions>[];
  final bodies = <String>[];
  final closeCalls = <bool>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final bytes = <int>[];
    if (requestStream != null) {
      await for (final chunk in requestStream) {
        bytes.addAll(chunk);
      }
    }
    bodies.add(utf8.decode(bytes));
    return await respond(options);
  }

  @override
  void close({bool force = false}) => closeCalls.add(force);
}

ResponseBody recorderResponse(int status, {String body = ''}) =>
    ResponseBody.fromString(
      body,
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
        if (status >= 300 && status < 400)
          'location': ['https://must-not-follow.example.test/'],
      },
    );
