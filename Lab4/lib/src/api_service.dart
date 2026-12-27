import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'support_request.dart';

/// Забезпечує взаємодію із зовнішнім REST API.
class ApiService {
  /// Отримує дані із зовнішнього API та перетворює їх на обʼєкти звернень.
  Future<List<SupportRequest>> fetchRequests({http.Client? httpClient}) async {
    final client = httpClient ?? http.Client();

    try {
      final url = Uri.parse('https://jsonplaceholder.typicode.com/todos');

      final response = await client.get(url);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException('Сервер повернув статус ${response.statusCode}');
      }

      try {
        final decoded =
            jsonDecode(utf8.decode(response.bodyBytes)) as List<Object?>;

        final now = DateTime.now();

        return decoded.map((item) {
          final data = item as Map<String, Object?>;
          final completed = data['completed'] as bool;

          return SupportRequest(
            id: data['id'] as int,
            client: 'Клієнт ${data['userId'] as int}',
            topic: data['title'] as String,
            priority: 'Medium',
            status: completed ? 'Closed' : 'Open',
            createdAt: now,
            closedAt: completed ? now : null,
          );
        }).toList();
      } on TypeError {
        throw const FormatException('Некоректна структура JSON-даних');
      }
    } on SocketException {
      throw const SocketException('Не вдалося підключитися до сервера');
    } on http.ClientException {
      throw http.ClientException('Помилка мережевого з’єднання');
    } on FormatException {
      throw const FormatException('Некоректний формат отриманих даних');
    } finally {
      if (httpClient == null) {
        client.close();
      }
    }
  }
}
