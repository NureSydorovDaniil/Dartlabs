import 'dart:io';

import 'package:http/http.dart' as http;

import 'network_error_demo.dart';

import 'package:args/args.dart';

import 'json_storage.dart';
import 'file_processor.dart';
import 'application.dart';
import 'support_request.dart';
import 'api_service.dart';

/// Створює та налаштовує парсер аргументів командного рядка.
ArgParser createArgParser() {
  final parser = ArgParser();

  parser.addFlag('help', abbr: 'h', negatable: false, help: 'Вивести довідку');

  parser.addOption(
    'status',
    abbr: 's',
    allowed: ['Open', 'InProgress', 'Closed'],
    help: 'Фільтрація за статусом',
  );

  parser.addOption(
    'priority',
    abbr: 'p',
    allowed: ['Low', 'Medium', 'High'],
    help: 'Фільтрація за пріоритетом',
  );

  parser.addOption('limit', abbr: 'l', help: 'Максимальна кількість звернень');

  parser.addCommand('list');
  parser.addCommand('stats');
  parser.addCommand('save');
  parser.addCommand('load');
  parser.addCommand('read-file');
  parser.addCommand('fetch');
  parser.addCommand('network-errors');

  return parser;
}

/// Виводить довідку щодо доступних команд та параметрів.
void printHelp(ArgParser parser) {
  print('Реєстр звернень до підтримки');
  print('\nВикористання: dart run [опції] <команда>');

  print('\nКоманди:');
  print('  list   Перегляд списку звернень');
  print('  stats  Перегляд статистики');
  print('  save   Збереження звернень у JSON-файл');
  print('  load   Завантаження звернень із JSON-файлу');
  print('  read-file   Потокове читання великого файлу');
  print('  fetch   Отримання звернень із зовнішнього API');
  print('  network-errors   Демонстрація мережевих помилок');

  print('\nОпції:');
  print(parser.usage);
}

/// Обробляє аргументи командного рядка та виконує вибрану команду.
Future<void> runCli(List<String> arguments) async {
  final parser = createArgParser();

  try {
    final results = parser.parse(arguments);

    if (results.flag('help') || arguments.isEmpty) {
      printHelp(parser);
      return;
    }

    final command = results.command?.name;
    final status = results.option('status');
    final priority = results.option('priority');
    final limit = results.option('limit');

    if (limit != null) {
      final value = int.tryParse(limit);

      if (value == null || value <= 0) {
        throw FormatException('Ліміт має бути додатним цілим числом');
      }
    }

    switch (command) {
      case 'list':
        final storage = JsonStorage();
        var requests = await storage.load();

        if (status != null) {
          requests = requests
              .where((request) => request.status == status)
              .toList();
        }

        if (priority != null) {
          requests = requests
              .where((request) => request.priority == priority)
              .toList();
        }

        if (limit != null) {
          requests = requests.take(int.parse(limit)).toList();
        }

        print('Знайдено звернень: ${requests.length}');

        for (final request in requests) {
          print(request);
        }

      case 'stats':
        final storage = JsonStorage();
        var requests = await storage.load();

        if (status != null) {
          requests = requests
              .where((request) => request.status == status)
              .toList();
        }

        if (priority != null) {
          requests = requests
              .where((request) => request.priority == priority)
              .toList();
        }

        if (limit != null) {
          requests = requests.take(int.parse(limit)).toList();
        }

        final open = requests
            .where((request) => request.status == 'Open')
            .length;

        final inProgress = requests
            .where((request) => request.status == 'InProgress')
            .length;

        final closed = requests
            .where((request) => request.status == 'Closed')
            .length;

        print('Статистика звернень:');
        print('Усього: ${requests.length}');
        print('Відкритих: $open');
        print('В обробці: $inProgress');
        print('Закритих: $closed');

      case 'save':
        final storage = JsonStorage();
        final requests = <SupportRequest>[];

        for (final line in rawRequests) {
          final result = parseLine(line);

          if (result.request != null) {
            requests.add(result.request!);
          }
        }

        await storage.save(requests);

        print('Збережено звернень: ${requests.length}');
        print('Шлях до файлу: ${storage.filePath}');

      case 'load':
        final storage = JsonStorage();
        final requests = await storage.load();

        print('Завантажено звернень: ${requests.length}');

        for (final request in requests) {
          print(request);
        }

      case 'read-file':
        final processor = FileProcessor();

        print('Створення великого текстового файлу...');

        await processor.generateFile(100000);

        final fileSize = await processor.getFileSize();

        print('Створено файл: ${processor.filePath}');
        print('Розмір файлу: $fileSize байт');
        print(
          'Розмір файлу: '
          '${(fileSize / 1024 / 1024).toStringAsFixed(2)} МіБ',
        );

        print('\nПерші три записи:');

        final stopwatch = Stopwatch()..start();

        final count = await processor.processFile();

        stopwatch.stop();

        print('\nОброблено записів: $count');
        print('Час читання: ${stopwatch.elapsedMilliseconds} мс');

      case 'fetch':
        final apiService = ApiService();

        print('Надсилання GET-запиту до зовнішнього API...');

        final stopwatch = Stopwatch()..start();

        final requests = await apiService.fetchRequests();

        stopwatch.stop();

        print('Дані успішно отримано');
        print('Кількість звернень: ${requests.length}');
        print('Час отримання: ${stopwatch.elapsedMilliseconds} мс');

        print('\nПерші п’ять звернень:');

        for (final request in requests.take(5)) {
          print(request);
        }

        final closed = requests
            .where((request) => request.status == 'Closed')
            .length;

        final open = requests
            .where((request) => request.status == 'Open')
            .length;

        print('\nСтатистика отриманих звернень:');
        print('Відкритих: $open');
        print('Закритих: $closed');

      case 'network-errors':
        await demonstrateNetworkErrors();

      default:
        printHelp(parser);
    }
  } on SocketException catch (error) {
    stderr.writeln('Мережева помилка: ${error.message}');
    exitCode = 1;
  } on http.ClientException catch (error) {
    stderr.writeln('Помилка підключення: ${error.message}');
    exitCode = 1;
  } on HttpException catch (error) {
    stderr.writeln('Помилка HTTP: ${error.message}');
    exitCode = 1;
  } on FormatException catch (error) {
    stderr.writeln('Помилка формату: ${error.message}');
    exitCode = 1;
  } on FileSystemException catch (error) {
    stderr.writeln('Помилка файлової системи: ${error.message}');
    exitCode = 1;
  } on ArgumentError catch (error) {
    stderr.writeln('Помилка аргументів: ${error.message}');
    exitCode = 1;
  }
}
