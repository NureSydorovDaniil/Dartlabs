import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'api_service.dart';

/// Демонструє обробку трьох рівнів помилок мережевої взаємодії.
Future<void> demonstrateNetworkErrors() async {
  final apiService = ApiService();

  final scenarios = <String, MockClient>{
    '1. Помилка мережевого з’єднання': MockClient((request) async {
      throw const SocketException('Відсутнє підключення до мережі');
    }),

    '2. Помилка HTTP-статусу': MockClient((request) async {
      return http.Response('Not Found', 404);
    }),

    '3. Помилка формату даних': MockClient((request) async {
      return http.Response('Invalid JSON', 200);
    }),
  };

  for (final scenario in scenarios.entries) {
    print('\n${scenario.key}');

    try {
      await apiService.fetchRequests(httpClient: scenario.value);
    } on SocketException catch (error) {
      print('Тип винятку: SocketException');
      print('Повідомлення: ${error.message}');
    } on http.ClientException catch (error) {
      print('Тип винятку: ClientException');
      print('Повідомлення: ${error.message}');
    } on HttpException catch (error) {
      print('Тип винятку: HttpException');
      print('Повідомлення: ${error.message}');
    } on FormatException catch (error) {
      print('Тип винятку: FormatException');
      print('Повідомлення: ${error.message}');
    } finally {
      scenario.value.close();
    }

    print('Помилку успішно оброблено');
  }

  print('\nДемонстрацію завершено');
}
