import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:shelf/shelf.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:labwork4/labwork4.dart';

void main() {
  late SupportRequest request1;
  late SupportRequest request2;
  late Directory tempDirectory;
  late JsonStorage storage;

  setUp(() async {
    request1 = SupportRequest(
      id: 1,
      client: 'Іван Петренко',
      topic: 'Помилка авторизації',
      priority: 'High',
      status: 'Open',
      createdAt: DateTime(2026, 12, 1),
      closedAt: null,
    );

    request2 = SupportRequest(
      id: 2,
      client: 'Олена Коваль',
      topic: 'Відновлення пароля',
      priority: 'Medium',
      status: 'Closed',
      createdAt: DateTime(2026, 12, 2),
      closedAt: DateTime(2026, 12, 4),
    );

    tempDirectory = await Directory.systemTemp.createTemp('labwork4_test_');

    storage = JsonStorage(directory: tempDirectory.path);
  });

  tearDown(() async {
    await tempDirectory.delete(recursive: true);
  });

  group('Серіалізація', () {
    test('Перетворення звернення у JSON', () {
      final json = request1.toJson();

      expect(json['id'], equals(1));
      expect(json['client'], equals('Іван Петренко'));
      expect(json['priority'], equals('High'));
      expect(json['status'], equals('Open'));
      expect(json['closedAt'], isNull);
    });

    test('Відновлення звернення з JSON', () {
      final restored = SupportRequest.fromJson(request2.toJson());

      expect(restored.toJson(), equals(request2.toJson()));
    });
  });

  group('JSON-сховище', () {
    test('Збереження та завантаження звернень', () async {
      await storage.save([request1, request2]);

      final items = await storage.load();

      expect(items.length, equals(2));
      expect(items.first.toJson(), equals(request1.toJson()));
      expect(items.last.toJson(), equals(request2.toJson()));
    });

    test('Завантаження відсутнього файлу', () async {
      final items = await storage.load();

      expect(items, isEmpty);
    });

    test('Збереження порожнього списку', () async {
      await storage.save([]);

      final items = await storage.load();

      expect(items, isEmpty);
      expect(await File(storage.filePath).exists(), isTrue);
    });
  });

  group('Аргументи командного рядка', () {
    test('Розбір команди list та параметрів', () {
      final parser = createArgParser();

      final result = parser.parse([
        '--status',
        'Open',
        '--priority',
        'High',
        '--limit',
        '5',
        'list',
      ]);

      expect(result.command?.name, equals('list'));
      expect(result.option('status'), equals('Open'));
      expect(result.option('priority'), equals('High'));
      expect(result.option('limit'), equals('5'));
    });

    test('Розбір параметра help', () {
      final parser = createArgParser();
      final result = parser.parse(['--help']);

      expect(result.flag('help'), isTrue);
    });

    test('Обробка некоректного статусу', () {
      final parser = createArgParser();

      expect(
        () => parser.parse(['--status', 'Unknown', 'list']),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('HTTP-сервіс', () {
    late HttpService service;

    setUp(() async {
      await storage.save([request1, request2]);

      service = HttpService(storage: storage);
    });

    test('GET /items з фільтрацією', () async {
      final response = await service.router.call(
        Request(
          'GET',
          Uri.parse('http://localhost/items?status=Open&priority=High'),
        ),
      );

      final body = jsonDecode(await response.readAsString()) as List<Object?>;

      expect(response.statusCode, equals(200));
      expect(body.length, equals(1));
      expect(body.first, equals(request1.toJson()));
      expect(
        response.headers['content-type'],
        equals('application/json; charset=utf-8'),
      );
    });

    test('GET /items/1 — існуюче звернення', () async {
      final response = await service.router.call(
        Request('GET', Uri.parse('http://localhost/items/1')),
      );

      final body = jsonDecode(await response.readAsString());

      expect(response.statusCode, equals(200));
      expect(body, equals(request1.toJson()));
    });

    test('GET /items/999 — відсутнє звернення', () async {
      final response = await service.router.call(
        Request('GET', Uri.parse('http://localhost/items/999')),
      );

      expect(response.statusCode, equals(404));
      expect(
        jsonDecode(await response.readAsString()),
        equals({'error': 'Звернення не знайдено'}),
      );
    });

    test('POST /items — створення звернення', () async {
      final data = request1.toJson();
      data['id'] = 3;

      final response = await service.router.call(
        Request(
          'POST',
          Uri.parse('http://localhost/items'),
          body: jsonEncode(data),
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      );

      expect(response.statusCode, equals(201));

      final items = await storage.load();

      expect(items.length, equals(3));
      expect(items.last.id, equals(3));
    });

    test('POST /items — некоректне тіло запиту', () async {
      final response = await service.router.call(
        Request(
          'POST',
          Uri.parse('http://localhost/items'),
          body: '{"id": 3}',
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      );

      expect(response.statusCode, equals(400));

      final items = await storage.load();

      expect(items.length, equals(2));
    });
  });

  group('Зовнішній REST API', () {
    test('Успішне отримання даних через MockClient', () async {
      final client = MockClient((request) async {
        expect(request.method, equals('GET'));
        expect(request.url.path, equals('/todos'));

        return http.Response(
          jsonEncode([
            {'userId': 1, 'id': 1, 'title': 'Test request', 'completed': false},
          ]),
          200,
        );
      });

      addTearDown(client.close);

      final service = ApiService();

      final items = await service.fetchRequests(httpClient: client);

      expect(items.length, equals(1));
      expect(items.first.id, equals(1));
      expect(items.first.topic, equals('Test request'));
      expect(items.first.status, equals('Open'));
    });

    test('Обробка помилки HTTP-статусу', () async {
      final client = MockClient((request) async {
        return http.Response('Not Found', 404);
      });

      addTearDown(client.close);

      final service = ApiService();

      await expectLater(
        service.fetchRequests(httpClient: client),
        throwsA(isA<HttpException>()),
      );
    });

    test('Обробка некоректного JSON', () async {
      final client = MockClient((request) async {
        return http.Response('Invalid JSON', 200);
      });

      addTearDown(client.close);

      final service = ApiService();

      await expectLater(
        service.fetchRequests(httpClient: client),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
