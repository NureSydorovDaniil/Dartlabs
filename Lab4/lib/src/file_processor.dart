import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// Забезпечує створення та потокове читання великих текстових файлів
class FileProcessor {
  /// Шлях до текстового файлу зі зверненнями
  final String filePath = p.join('data', 'large_requests.txt');

  /// Створює текстовий файл із заданою кількістю записів
  Future<void> generateFile(int count) async {
    final file = File(filePath);

    await file.parent.create(recursive: true);

    final sink = file.openWrite(encoding: utf8);

    try {
      for (var i = 1; i <= count; i++) {
        sink.writeln('$i;Клієнт $i;Проблема з сервісом;High;Open;2026-12-01;');

        if (i % 1000 == 0) {
          await sink.flush();
        }
      }
    } finally {
      await sink.close();
    }
  }

  /// Виконує потокове читання текстового файлу, виводить перші три записи та повертає загальну
  Future<int> processFile() async {
    final lines = File(filePath)
        .openRead()
        .transform(utf8.decoder)
        .transform(const LineSplitter());

    var count = 0;

    await for (final line in lines) {
      count++;

      if (count <= 3) {
        print(line);
      }
    }

    return count;
  }

  /// Повертає розмір текстового файлу в байтах
  Future<int> getFileSize() async {
    return File(filePath).length();
  }
}
