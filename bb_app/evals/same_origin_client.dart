import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

const evalServer = String.fromEnvironment('EVAL_SERVER',
    defaultValue: 'http://localhost:8080');

/// How many replies came from each model.
///
/// When a model has used up its free requests for the day, the next one
/// answers. The score is then that model's score.
final answeredBy = <String, int>{};

/// The proxy only answers its own web page, so say that we are that page.
class SameOriginClient extends http.BaseClient {
  final _inner = IOClient(HttpClient());

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final response = await http.Response.fromStream(
        await _inner.send(request..headers['origin'] = evalServer));
    if (response.statusCode == 200) {
      if (jsonDecode(utf8.decode(response.bodyBytes))
          case {'model': final String model}) {
        answeredBy.update(model, (count) => count + 1, ifAbsent: () => 1);
      }
    }
    return http.StreamedResponse(
        Stream.value(response.bodyBytes), response.statusCode,
        request: request,
        headers: response.headers,
        reasonPhrase: response.reasonPhrase);
  }

  @override
  void close() => _inner.close();
}
