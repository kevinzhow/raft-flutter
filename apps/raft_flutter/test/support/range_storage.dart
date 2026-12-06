// A loopback storage host for download tests (#398).
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

/// A storage host that serves one body, honours `Range: bytes=N-` (206 with
/// `Content-Range`), can hold the body after [holdAfter] bytes until [release]
/// and can cut the first response after [cutAfter] bytes.
class RangeStorage {
  RangeStorage._(this.server);
  final HttpServer server;
  late Uint8List body;
  int? holdAfter, cutAfter;
  Completer<void> gate = Completer<void>();
  final ranges = <String?>[];
  final ifRanges = <String?>[];

  static Future<RangeStorage> start(int length) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final storage = RangeStorage._(server)
      ..body = Uint8List.fromList([for (var i = 0; i < length; i++) i % 251]);
    server.listen(storage._serve);
    return storage;
  }

  Future<void> _serve(HttpRequest request) async {
    final range = request.headers.value('range');
    ranges.add(range);
    ifRanges.add(request.headers.value('if-range'));
    final response = request.response;
    var start = 0;
    final match = RegExp(r'^bytes=(\d+)-$').firstMatch(range ?? '');
    if (match != null) start = int.parse(match[1]!);
    response.headers.set('etag', '"v1"');
    response.headers.set('accept-ranges', 'bytes');
    if (start > 0) {
      response.statusCode = 206;
      response.headers.set(
        'content-range',
        'bytes $start-${body.length - 1}/${body.length}',
      );
    }
    response.contentLength = body.length - start;
    final rest = body.sublist(start);
    final cut = ranges.length == 1 ? cutAfter : null;
    if (cut != null) {
      // Headers promise the whole body; the connection dies part way.
      final socket = await response.detachSocket();
      socket.add(rest.sublist(0, cut));
      await socket.flush();
      socket.destroy();
      return;
    }
    final hold = holdAfter;
    if (hold != null && start < hold) {
      response.add(rest.sublist(0, hold - start));
      await response.flush();
      await gate.future;
      response.add(rest.sublist(hold - start));
    } else {
      response.add(rest);
    }
    await response.close();
  }

  void release() {
    if (!gate.isCompleted) gate.complete();
  }

  String url(String path) => 'http://127.0.0.1:${server.port}$path';
  Future<void> close() async {
    release();
    await server.close(force: true);
  }
}
