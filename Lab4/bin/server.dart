import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:labwork4/labwork4.dart';

Future<void> main() async {
  final service = HttpService();

  final handler = const Pipeline()
      .addMiddleware(logRequests())
      .addHandler(service.router.call);

  final server = await shelf_io.serve(handler, '127.0.0.1', 8080);

  print(
    'HTTP-сервер запущено: '
    'http://${server.address.host}:${server.port}',
  );
}
