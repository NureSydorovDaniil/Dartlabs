import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'support_request.dart';

/// Забезпечує збереження та завантаження звернень у форматі JSON
class JsonStorage {
  /// Шлях до JSON-файлу зі зверненнями
  final String filePath;

  /// Створює файлове сховище у вказаному каталозі, якщо каталог не задано, використовується каталог data
  JsonStorage({String? directory})
    : filePath = p.join(directory ?? 'data', 'requests.json');

  /// Зберігає список звернень у JSON-файл, за необхідності створює каталог для збереження даних
  Future<void> save(List<SupportRequest> requests) async {
    final file = File(filePath);
    await file.parent.create(recursive: true);

    final data = requests.map((request) => request.toJson()).toList();

    final json = const JsonEncoder.withIndent('  ').convert(data);

    await file.writeAsString(json, encoding: utf8);
  }

  /// Завантажує список звернень із JSON-файлу, якщо файл відсутній, повертає порожній список
  Future<List<SupportRequest>> load() async {
    final file = File(filePath);

    if (!await file.exists()) {
      return [];
    }

    final content = await file.readAsString(encoding: utf8);

    final decoded = jsonDecode(content) as List<Object?>;

    return decoded.map((item) {
      return SupportRequest.fromJson(
        Map<String, Object?>.from(item as Map<String, dynamic>),
      );
    }).toList();
  }
}
