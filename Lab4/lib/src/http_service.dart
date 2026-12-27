import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import 'json_storage.dart';
import 'support_request.dart';

/// Реалізує HTTP-сервіс для роботи з реєстром звернень.
class HttpService {
  /// Файлове сховище даних, яке використовує HTTP-сервіс.
  final JsonStorage storage;

  /// Створює HTTP-сервіс із заданим або стандартним сховищем.
  HttpService({JsonStorage? storage}) : storage = storage ?? JsonStorage();

  /// Налаштовує та повертає маршрутизатор HTTP-запитів.
  Router get router {
    final router = Router();

    router.get('/items', getItems);
    router.get('/items/<id>', getItemById);
    router.post('/items', createItem);

    return router;
  }

  /// Формує HTTP-відповідь у форматі JSON з кодуванням UTF-8.
  Response jsonResponse(Object data, {int statusCode = 200}) {
    return Response(
      statusCode,
      body: jsonEncode(data),
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }

  /// Повертає список звернень із можливістю фільтрації.
  Future<Response> getItems(Request request) async {
    var items = await storage.load();

    final parameters = request.url.queryParameters;

    final status = parameters['status'];
    final priority = parameters['priority'];

    if (status != null) {
      items = items.where((item) => item.status == status).toList();
    }

    if (priority != null) {
      items = items.where((item) => item.priority == priority).toList();
    }

    return jsonResponse(items.map((item) => item.toJson()).toList());
  }

  /// Повертає звернення за ідентифікатором або відповідь із помилкою.
  Future<Response> getItemById(Request request, String id) async {
    final itemId = int.tryParse(id);

    if (itemId == null) {
      return jsonResponse({
        'error': 'Некоректний ідентифікатор',
      }, statusCode: 400);
    }

    final items = await storage.load();

    for (final item in items) {
      if (item.id == itemId) {
        return jsonResponse(item.toJson());
      }
    }

    return jsonResponse({'error': 'Звернення не знайдено'}, statusCode: 404);
  }

  /// Перевіряє дані запиту та створює нове звернення у сховищі.
  Future<Response> createItem(Request request) async {
    late SupportRequest item;

    try {
      final body = await request.readAsString(utf8);
      final decoded = jsonDecode(body);

      if (decoded is! Map<String, Object?>) {
        throw const FormatException('Очікується JSON-об’єкт');
      }

      item = SupportRequest.fromJson(decoded);

      if (item.id <= 0 ||
          item.client.trim().isEmpty ||
          item.topic.trim().isEmpty ||
          !['Low', 'Medium', 'High'].contains(item.priority) ||
          !['Open', 'InProgress', 'Closed'].contains(item.status) ||
          (item.status == 'Closed' && item.closedAt == null) ||
          (item.status != 'Closed' && item.closedAt != null) ||
          (item.closedAt?.isBefore(item.createdAt) ?? false)) {
        throw const FormatException('Некоректні дані звернення');
      }
    } on FormatException {
      return jsonResponse({'error': 'Некоректне тіло запиту'}, statusCode: 400);
    } on TypeError {
      return jsonResponse({'error': 'Некоректні типи даних'}, statusCode: 400);
    } on ArgumentError {
      return jsonResponse({
        'error': 'Некоректні дані звернення',
      }, statusCode: 400);
    }

    final items = await storage.load();

    if (items.any((existing) => existing.id == item.id)) {
      return jsonResponse({
        'error': 'Звернення з таким ID вже існує',
      }, statusCode: 400);
    }

    items.add(item);

    await storage.save(items);

    return jsonResponse(item.toJson(), statusCode: 201);
  }
}
