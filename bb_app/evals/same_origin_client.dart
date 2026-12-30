import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

const evalServer = String.fromEnvironment('EVAL_SERVER',
    defaultValue: 'http://localhost:8080');

/// The proxy only answers its own web page, so say that we are that page.
class SameOriginClient extends http.BaseClient {
  final _inner = IOClient(HttpClient());

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      _inner.send(request..headers['origin'] = evalServer);

  @override
  void close() => _inner.close();
}
