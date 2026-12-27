import 'dart:isolate';

import 'package:labwork4/src/request_event.dart';

import 'dart:async';

import 'package:labwork4/src/async_repository.dart';
import 'package:labwork4/src/request_priority.dart';
import 'package:labwork4/src/repository.dart';
import 'package:labwork4/src/date_time_extension.dart';
import 'package:labwork4/src/support_comment.dart';
import 'package:labwork4/src/request_state.dart';
import 'package:labwork4/src/support_request.dart';

/// Глобальний лічильник для демонстрації роботи застосунку.
int globalCounter = 0;

/// Початковий набір текстових записів зі зверненнями.
const List<String> rawRequests = [
  '1;Іван Петренко;Помилка авторизації;High;Closed;2026-12-01;2026-12-03',
  '2;Олена Коваль;Відновлення пароля;Medium;Closed;2026-12-02;2026-12-04',
  '3;Андрій Бондар;Помилка оплати;High;Open;2026-12-03;',
  '4;Марія Шевченко;Зміна профілю;Low;Closed;2026-12-04;2026-12-05',
  '5;Олександр Ткаченко;Недоступність сервісу;High;InProgress;2026-12-05;',
  '6;Анна Кравченко;Проблема з поштою;Medium;Open;2026-12-06;',
  '7;Дмитро Мельник;Оновлення даних;Low;Closed;2026-12-07;2026-12-08',
  '8;Софія Мороз;Помилка завантаження;Medium;InProgress;2026-12-08;',
  '9;Максим Лисенко;Блокування акаунта;High;Closed;2026-12-09;2026-12-12',
  '10;Юлія Савченко;Налаштування сповіщень;Low;Open;2026-12-10;',
  '11;Артем Романенко;Повільна робота сервісу;Medium;InProgress;2026-12-11;',
  '12;Катерина Бойко;Видалення акаунта;Low;Closed;2026-12-12;2026-12-14',

  // спец неправ записи для задания
  '13;Олег Павленко;Помилка входу;High;Open;2026-12-13',
  'ABC;Наталія Гриценко;Помилка оплати;High;Open;2026-12-14;',
  '15;Віктор Олійник;Проблема з профілем;Medium;Open;invalid-date;',
];

/// Перетворює текстовий рядок на звернення або повертає опис помилки.
({SupportRequest? request, String? error}) parseLine(String line) {
  try {
    return (request: SupportRequest.fromCsv(line), error: null);
  } on FormatException catch (error) {
    return (request: null, error: error.message);
  }
}

/// Перевіряє коректність даних звернення та повертає список помилок.
List<String> validateRequest(SupportRequest request) {
  final errors = <String>[];
  const priorities = ['Low', 'Medium', 'High'];
  const statuses = ['Open', 'InProgress', 'Closed'];

  if (request.id <= 0) {
    errors.add('Номер звернення має бути більшим за 0');
  }
  if (request.client.trim().isEmpty) {
    errors.add('Ім’я клієнта не може бути порожнім');
  }
  if (request.topic.trim().isEmpty) {
    errors.add('Тема звернення не може бути порожньою');
  }
  if (!priorities.contains(request.priority)) {
    errors.add('Недопустимий пріоритет');
  }
  if (!statuses.contains(request.status)) {
    errors.add('Недопустимий статус');
  }
  if (request.createdAt.isAfter(DateTime.now())) {
    errors.add('Дата створення не може бути в майбутньому');
  }
  final closedAt = request.closedAt;
  if (closedAt != null && closedAt.isBefore(request.createdAt)) {
    errors.add('Дата закриття раніше дати створення');
  }
  if (request.status == 'Closed' && closedAt == null) {
    errors.add('Відсутня дата закриття звернення');
  }
  if (request.status != 'Closed' && closedAt != null) {
    errors.add('Незакрите звернення має дату закриття');
  }

  return errors;
}

/// Повертає список звернень із високим пріоритетом.
List<SupportRequest> filterHighPriority(List<SupportRequest> requests) {
  return requests.where((request) => request.priority == 'High').toList();
}

/// Формує список тем звернень.
List<String> getRequestTopics(List<SupportRequest> requests) {
  return requests.map((request) => '${request.id}. ${request.topic}').toList();
}

/// Обчислює загальну тривалість закриття звернень у днях.
int calculateTotalClosingDays(List<SupportRequest> requests) {
  return requests
      .where((request) => request.closedAt != null)
      .map((request) => request.closedAt!.difference(request.createdAt).inDays)
      .fold<int>(0, (sum, days) => sum + days);
}

/// Обчислює середню тривалість закриття звернень.
double calculateAverageClosingDays(List<SupportRequest> requests) {
  final closedCount = requests
      .where((request) => request.closedAt != null)
      .length;

  if (closedCount == 0) {
    return 0.0;
  }

  return calculateTotalClosingDays(requests) / closedCount;
}

/// Групує звернення за їхніми статусами.
Map<String, List<SupportRequest>> groupByStatus(List<SupportRequest> requests) {
  final groups = <String, List<SupportRequest>>{};
  for (final request in requests) {
    groups.putIfAbsent(request.status, () => <SupportRequest>[]).add(request);
  }
  return groups;
}

/// Визначає кількість звернень у кожній групі статусів.
Map<String, int> countByStatus(Map<String, List<SupportRequest>> groups) {
  return groups.map(
    (status, items) =>
        MapEntry(status, items.fold<int>(0, (count, request) => count + 1)),
  );
}

/// Сортує список звернень за пріоритетом.
List<SupportRequest> sortByPriority(
  List<SupportRequest> requests, {
  bool ascending = true,
}) {
  final sorted = [...requests];

  sorted.sort((a, b) {
    final comparison = (a.priorityType?.weight ?? 0).compareTo(
      b.priorityType?.weight ?? 0,
    );

    return ascending ? comparison : -comparison;
  });

  return sorted;
}

/// Сортує список звернень за датою.
List<SupportRequest> sortByDate(
  List<SupportRequest> requests, {
  bool ascending = true,
}) {
  final sorted = [...requests];
  sorted.sort((a, b) {
    final comparison = a.createdAt.compareTo(b.createdAt);
    return ascending ? comparison : -comparison;
  });

  return sorted;
}

/// Формує текстовий звіт про звернення.
String generateReport(
  List<SupportRequest> requests, {
  String title = 'Звіт служби підтримки',
  bool showDetails = true,
  String separator = '--------------------------------',
}) {
  final buffer = StringBuffer();
  final groups = groupByStatus(requests);
  final counts = countByStatus(groups);
  buffer.writeln(separator);
  buffer.writeln(title);
  buffer.writeln(separator);
  buffer.writeln('Усього звернень: ${requests.length}');
  buffer.writeln('Закриті: ${counts['Closed'] ?? 0}');
  buffer.writeln('Відкриті: ${counts['Open'] ?? 0}');
  buffer.writeln('В обробці: ${counts['InProgress'] ?? 0}');
  buffer.writeln('Високий пріоритет: ${filterHighPriority(requests).length}');

  buffer.writeln(
    'Середня тривалість закриття: '
    '${calculateAverageClosingDays(requests).toStringAsFixed(2)} дня',
  );

  if (showDetails) {
    buffer.writeln('\nДетальний список звернень:');

    for (final request in requests) {
      buffer.writeln(
        '${request.id} | ${request.client} | '
        '${request.priority} | ${request.status}',
      );
    }
  }
  buffer.writeln(separator);
  return buffer.toString();
}

/// Створює функцію фільтрації звернень за заданим пріоритетом.
bool Function(SupportRequest) createPriorityFilter(String priority) {
  return (SupportRequest request) {
    return request.priority == priority;
  };
}

/// Регулярний вираз для перевірки імені клієнта.
final clientPattern = RegExp(
  r'^(?<firstName>[А-ЯІЇЄҐ][а-яіїєґ]+)\s+'
  r'(?<lastName>[А-ЯІЇЄҐ][а-яіїєґ]+)$',
);

/// Перевіряє відповідність імені клієнта встановленому формату.
bool validateClientName(String client) {
  return clientPattern.hasMatch(client);
}

/// Маскує імʼя клієнта для обмеження відображення персональних даних.
String maskClientName(String client) {
  return client.replaceAllMapped(clientPattern, (match) {
    final regMatch = match as RegExpMatch;

    final firstName = regMatch.namedGroup('firstName')!;
    final lastName = regMatch.namedGroup('lastName')!;

    final maskedLastName = lastName[0] + '*' * (lastName.length - 1);

    return '$firstName $maskedLastName';
  });
}

/// Обчислює вік звернення відносно заданої дати.
int calculateRequestAge(SupportRequest request, DateTime currentDate) {
  final Duration age = currentDate.difference(request.createdAt);

  return age.inDays;
}

/// Обчислює тривалість обробки звернення у днях.
int calculateProcessingDays(SupportRequest request, DateTime currentDate) {
  final endDate = request.closedAt ?? currentDate;
  final Duration duration = endDate.difference(request.createdAt);

  return duration.inDays;
}

/// Формує статистичні показники за списком звернень.
({int total, int closed, int active, double averageClosingDays})
getRequestStatistics(List<SupportRequest> requests) {
  final closed = requests.where((request) => request.isClosed).length;

  return (
    total: requests.length,
    closed: closed,
    active: requests.length - closed,
    averageClosingDays: calculateAverageClosingDays(requests),
  );
}

/// Класифікує звернення відповідно до його характеристик.
String classifyRequest(SupportRequest request) {
  return switch (request) {
    SupportRequest(priority: 'High', status: final status)
        when status != 'Closed' =>
      'Потребує термінової обробки',

    SupportRequest(status: 'Closed') => 'Обробку завершено',

    SupportRequest(status: 'InProgress') => 'Звернення перебуває в обробці',

    SupportRequest(status: 'Open') => 'Очікує обробки',

    _ => 'Невідомий стан звернення',
  };
}

/// Імітує асинхронну обробку звернення за ідентифікатором.
Future<void> processRequest(int id) async {
  await Future<void>.delayed(const Duration(milliseconds: 500));

  print('Звернення №$id оброблено');
}

/// Демонструє асинхронну обробку звернення з виникненням помилки.
Future<String> processRequestWithError(int id) async {
  await Future<void>.delayed(const Duration(milliseconds: 500));

  if (id == 2) {
    throw Exception('Помилка обробки звернення №$id');
  }

  return 'Звернення №$id успішно оброблено';
}

/// Створює потік подій із демонстрацією обробки помилок.
Stream<RequestEvent> createErrorStream() {
  final controller = StreamController<RequestEvent>();

  controller.add(
    const RequestEvent(
      requestId: 3,
      oldStatus: 'Open',
      newStatus: 'InProgress',
    ),
  );

  controller.addError(Exception('Помилка зміни статусу звернення'));

  controller.add(
    const RequestEvent(
      requestId: 3,
      oldStatus: 'InProgress',
      newStatus: 'Closed',
    ),
  );

  unawaited(controller.close());
  return controller.stream;
}

/// Підраховує кількість простих чисел у заданому діапазоні.
int countPrimes(int limit) {
  var count = 0;

  for (var number = 2; number <= limit; number++) {
    var isPrime = true;

    for (var divisor = 2; divisor * divisor <= number; divisor++) {
      if (number % divisor == 0) {
        isPrime = false;
        break;
      }
    }

    if (isPrime) {
      count++;
    }
  }

  return count;
}

/// Запускає демонстрацію основних можливостей застосунку.
Future<void> runApplication() async {
  final requests = <SupportRequest>[];
  final errors = <String>[];

  for (final line in rawRequests) {
    final result = parseLine(line);
    final request = result.request;

    if (request != null) {
      requests.add(request);
    } else {
      errors.add('${result.error}: $line');
    }
  }

  print('Реєстр звернень до підтримки');
  print('Усього записів: ${rawRequests.length}');
  print('Успішно розібрано: ${requests.length}');
  print('Пошкоджених записів: ${errors.length}');

  print('\nКоректні записи:');
  for (final request in requests) {
    print(
      '${request.id} | ${request.client} | '
      '${request.topic} | ${request.status}',
    );
  }

  print('\nПомилки розбору:');
  for (final error in errors) {
    print(error);
  }

  print('\nРезультати валідації:');
  for (final request in requests) {
    final violations = validateRequest(request);

    if (violations.isEmpty) {
      print('Звернення №${request.id}: коректне');
    } else {
      print('Звернення №${request.id}:');

      for (final violation in violations) {
        print('  - $violation');
      }
    }
  }

  print('\nТестування валідатора:');
  final testRequest = SupportRequest(
    id: -1,
    client: '',
    topic: '',
    priority: 'Unknown',
    status: 'Closed',
    createdAt: DateTime(2026, 12, 10),
    closedAt: DateTime(2026, 12, 5),
  );

  final testErrors = validateRequest(testRequest);

  print('Виявлено порушень: ${testErrors.length}');

  for (final error in testErrors) {
    print('  - $error');
  }

  final validRequests = requests
      .where((request) => validateRequest(request).isEmpty)
      .toList();

  print('\nОбробка колекцій:');

  print('\nЗвернення з високим пріоритетом:');

  final highPriority = filterHighPriority(validRequests);

  for (final request in highPriority) {
    print('${request.id} | ${request.topic}');
  }

  print('Кількість: ${highPriority.length}');

  print('\nСписок тем звернень:');

  final topics = getRequestTopics(validRequests);

  for (final topic in topics) {
    print(topic);
  }

  print('\nАгреговані показники:');

  final totalDays = calculateTotalClosingDays(validRequests);
  final averageDays = calculateAverageClosingDays(validRequests);

  print('Загальна тривалість закриття: $totalDays днів');
  print(
    'Середня тривалість закриття: '
    '${averageDays.toStringAsFixed(2)} дня',
  );

  print('\nГрупування звернень за статусом:');

  final groups = groupByStatus(validRequests);
  final statusCounts = countByStatus(groups);

  for (final entry in groups.entries) {
    print('\nСтатус: ${entry.key}');

    for (final request in entry.value) {
      print('${request.id} | ${request.topic}');
    }

    print('Кількість звернень: ${statusCounts[entry.key]}');
  }

  print('\nСортування за пріоритетом:');

  final sortedByPriority = sortByPriority(validRequests, ascending: false);

  for (final request in sortedByPriority) {
    print(
      '${request.id} | ${request.priority} | '
      '${request.topic}',
    );
  }

  print('\nСортування за датою створення:');

  final sortedByDate = sortByDate(validRequests, ascending: false);

  for (final request in sortedByDate) {
    print(
      '${request.id} | '
      '${request.createdAt.toIso8601String().split('T')[0]} | '
      '${request.topic}',
    );
  }

  print('\nФормування текстового звіту:');

  print(generateReport(validRequests));

  print(
    generateReport(
      validRequests,
      title: 'Скорочений звіт',
      showDetails: false,
      separator: '================================',
    ),
  );

  print('\nВикористання замикання:');

  final highFilter = createPriorityFilter('High');
  final lowFilter = createPriorityFilter('Low');

  final highRequests = validRequests.where(highFilter).toList();
  final lowRequests = validRequests.where(lowFilter).toList();

  print('\nЗвернення з високим пріоритетом:');

  for (final request in highRequests) {
    print('${request.id} | ${request.priority} | ${request.topic}');
  }

  print('Кількість: ${highRequests.length}');

  print('\nЗвернення з низьким пріоритетом:');

  for (final request in lowRequests) {
    print('${request.id} | ${request.priority} | ${request.topic}');
  }

  print('Кількість: ${lowRequests.length}');

  print('\nРобота з регулярними виразами:');

  print('\nПеревірка імен клієнтів:');

  for (final request in validRequests) {
    final isValid = validateClientName(request.client);

    print(
      '${request.client}: '
      '${isValid ? "коректне" : "некоректне"}',
    );
  }

  print('\nТестування некоректних значень:');

  const testNames = ['Іван123 Петренко', 'іван петренко', 'Іван'];

  for (final name in testNames) {
    print(
      '$name: '
      '${validateClientName(name) ? "коректне" : "некоректне"}',
    );
  }

  print('\nМаскування персональних даних:');

  for (final request in validRequests) {
    print(
      '${request.client} -> '
      '${maskClientName(request.client)}',
    );
  }

  print('\nРобота з датами та тривалістю:');

  final currentDate = DateTime.now();

  print(
    'Поточна дата: '
    '${currentDate.toIso8601String().split('T')[0]}',
  );

  for (final request in validRequests) {
    final age = calculateRequestAge(request, currentDate);

    final processingDays = calculateProcessingDays(request, currentDate);

    print('\nЗвернення №${request.id}');
    print('Тема: ${request.topic}');
    print('Статус: ${request.status}');
    print('Вік звернення: $age днів');
    print('Тривалість обробки: $processingDays днів');
  }

  print('\nПеревірка класу SupportRequest:');

  for (final request in validRequests) {
    print('\n$request');
    print('Закрите: ${request.isClosed}');
    print('Вік (днів): ${request.ageInDays}');
    print(
      'Тривалість обробки (днів): '
      '${request.processingDays}',
    );
  }

  print('\nПеревірка іменованого конструктора:');

  final csvRequest = SupportRequest.fromCsv(rawRequests.first);

  print(csvRequest);

  print('\nПеревірка фабричного конструктора:');

  final cachedRequest1 = SupportRequest.cached(rawRequests.first);

  final cachedRequest2 = SupportRequest.cached(rawRequests.first);

  print('Перший об’єкт: $cachedRequest1');
  print('Другий об’єкт: $cachedRequest2');

  print(
    'Один і той самий об’єкт: '
    '${identical(cachedRequest1, cachedRequest2)}',
  );

  print('\nПеревірка оператора == та hashCode:');

  final request1 = SupportRequest.fromCsv(rawRequests.first);
  final request2 = SupportRequest.fromCsv(rawRequests.first);

  print('Перший об’єкт: $request1');
  print('Другий об’єкт: $request2');

  print('Один екземпляр: ${identical(request1, request2)}');
  print('Об’єкти рівні: ${request1 == request2}');

  print('Хеш-код першого об’єкта: ${request1.hashCode}');
  print('Хеш-код другого об’єкта: ${request2.hashCode}');

  final requestSet = <SupportRequest>{request1, request2};

  print('Кількість об’єктів у Set: ${requestSet.length}');

  print('\nПеревірка ієрархії класів та поліморфізму:');

  for (final request in validRequests) {
    final RequestState state = request.state;

    print('Звернення №${request.id}');
    print('Тип об’єкта: ${state.runtimeType}');
    print('Опис: ${state.describe()}');
    print('');
  }

  print('\nПеревірка вичерпного switch-виразу:');

  const states = <RequestState>[
    OpenState(),
    InProgressState(),
    ClosedState(),
    CancelledState(),
  ];

  for (final state in states) {
    print('${state.runtimeType}: ${getStateAction(state)}');
  }

  print('\nПеревірка mixin AgeCalculation:');

  final requestForMixin = validRequests.first;

  final comment = SupportComment(
    id: 1,
    requestId: requestForMixin.id,
    author: 'Оператор підтримки',
    text: 'Звернення прийнято в обробку',
    createdAt: DateTime(2026, 12, 2),
  );

  print('Тип: ${requestForMixin.runtimeType}');
  print('Тема: ${requestForMixin.topic}');
  print('Вік звернення: ${requestForMixin.ageInDays} днів');

  print('');

  print('Тип: ${comment.runtimeType}');
  print('Автор: ${comment.author}');
  print('Коментар: ${comment.text}');
  print('Вік коментаря: ${comment.ageInDays} днів');

  print('\nПеревірка extension DateTimeFormatting:');

  final requestForExtension = validRequests.first;

  print('Звернення №${requestForExtension.id}');
  print('Тема: ${requestForExtension.topic}');

  print('Початковий формат: ${requestForExtension.createdAt}');

  print('Дата створення: ${requestForExtension.createdAt.formattedDate}');

  print(
    'Дата закриття: '
    '${requestForExtension.closedAt?.formattedDate ?? "Відсутня"}',
  );

  print('\nПеревірка узагальненого репозиторію:');

  final requestRepository = Repository<SupportRequest>();

  for (final request in validRequests) {
    requestRepository.add(request);
  }

  print('Кількість звернень: ${requestRepository.count}');

  print('\nПошук звернення за номером 3:');
  print(requestRepository.findById(3));

  print('\nПошук неіснуючого звернення №999:');
  print(requestRepository.findById(999));

  print('\nЗвернення з високим пріоритетом:');

  final highPriorityRequests = requestRepository.where(
    (request) => request.priority == 'High',
  );

  for (final request in highPriorityRequests) {
    print(request);
  }

  print('\nПеревірка репозиторію коментарів:');

  final commentRepository = Repository<SupportComment>();

  commentRepository.add(comment);

  print('Кількість коментарів: ${commentRepository.count}');
  print('Текст коментаря: ${commentRepository.findById(1)?.text}');

  print('\nПеревірка enum RequestPriority:');

  for (final priority in RequestPriority.values) {
    print(
      '${priority.label} | '
      'Вага: ${priority.weight} | '
      '${priority.describe()}',
    );
  }

  final requestForEnum = validRequests.first;

  print('\nПріоритет конкретного звернення:');
  print('Звернення №${requestForEnum.id}');
  print('Тема: ${requestForEnum.topic}');
  print('Пріоритет: ${requestForEnum.priorityType?.describe()}');
  print('Вага: ${requestForEnum.priorityType?.weight}');

  print('\nПеревірка невідомого пріоритету:');
  print(RequestPriority.fromLabel('Unknown'));

  print('\nПеревірка Records та деструктуризації:');

  final (:total, :closed, :active, :averageClosingDays) = getRequestStatistics(
    validRequests,
  );

  print('Загальна кількість звернень: $total');
  print('Закриті звернення: $closed');
  print('Незакриті звернення: $active');
  print(
    'Середня тривалість закриття: '
    '${averageClosingDays.toStringAsFixed(2)} дня',
  );

  print('\nПеревірка Pattern matching з guard-умовою:');

  for (final request in validRequests.take(6)) {
    print('Звернення №${request.id}');
    print('Тема: ${request.topic}');
    print('Пріоритет: ${request.priority}');
    print('Статус: ${request.status}');
    print('Результат: ${classifyRequest(request)}');
    print('');
  }

  print('\nАсинхронний репозиторій:');

  final asyncRepository = AsyncRepository<SupportRequest>();
  await asyncRepository.save(validRequests[0]);
  await asyncRepository.save(validRequests[1]);
  await asyncRepository.save(validRequests[2]);
  final savedRequests = await asyncRepository.loadAll();
  print('Збережено звернень: ${savedRequests.length}');
  final loadedRequest = await asyncRepository.load(1);
  print('Завантажене звернення: $loadedRequest');
  final missingRequest = await asyncRepository.load(999);
  print('Звернення №999: $missingRequest');
  final deleted = await asyncRepository.delete(2);
  print('Звернення №2 видалено: $deleted');
  final remainingRequests = await asyncRepository.loadAll();
  print('Залишилося звернень: ${remainingRequests.length}');
  final deletedRequest = await asyncRepository.load(2);
  print('Звернення №2 після видалення: $deletedRequest');

  print('\nДемонстрація забутого await:');
  final demoRepository = AsyncRepository<SupportRequest>();

  print('\nВиконання без await:');
  // ignore: unawaited_futures
  demoRepository.save(validRequests[0]);

  print('Кількість звернень: ${demoRepository.count}');
  await Future<void>.delayed(const Duration(milliseconds: 500));

  print(
    'Кількість звернень після затримки: '
    '${demoRepository.count}',
  );
  print('\nВиконання з await:');
  await demoRepository.save(validRequests[1]);
  print('Кількість звернень: ${demoRepository.count}');

  print('\nПорівняння часу виконання операцій:');
  print('\nПослідовне виконання:');
  final sequentialStopwatch = Stopwatch()..start();
  await processRequest(1);
  await processRequest(2);
  await processRequest(3);
  sequentialStopwatch.stop();

  print(
    'Час виконання: '
    '${sequentialStopwatch.elapsedMilliseconds} мс',
  );
  print('\nОдночасне виконання:');
  final concurrentStopwatch = Stopwatch()..start();
  await Future.wait([processRequest(1), processRequest(2), processRequest(3)]);
  concurrentStopwatch.stop();

  print(
    'Час виконання: '
    '${concurrentStopwatch.elapsedMilliseconds} мс',
  );
  final speedup =
      sequentialStopwatch.elapsedMilliseconds /
      concurrentStopwatch.elapsedMilliseconds;
  print('\nПрискорення: ${speedup.toStringAsFixed(2)} раза');

  print('\nОбробка помилок асинхронних операцій:');
  print('\nВикористання Future.wait:');
  try {
    final results = await Future.wait([
      processRequestWithError(1),
      processRequestWithError(2),
      processRequestWithError(3),
    ]);

    print('Результати: $results');
  } catch (error) {
    print('Отримана помилка: $error');
  }

  print('\nВикористання .wait та ParallelWaitError:');
  try {
    final results = await [
      processRequestWithError(1),
      processRequestWithError(2),
      processRequestWithError(3),
    ].wait;

    print('Результати: $results');
  } on ParallelWaitError<List<String?>, List<AsyncError?>> catch (error) {
    print('Результати операцій:');

    for (var i = 0; i < error.values.length; i++) {
      final value = error.values[i];
      final operationError = error.errors[i];

      if (operationError != null) {
        print('Операція №${i + 1}: ${operationError.error}');
      } else {
        print('Операція №${i + 1}: $value');
      }
    }
  }

  print('\nПерехоплення асинхронної помилки з await:');
  try {
    await processRequestWithError(2);
  } catch (error) {
    print('Помилку перехоплено: $error');
  }
  print('Програма продовжує виконання');

  print('\nАсинхронний генератор звернень:');
  final streamRepository = AsyncRepository<SupportRequest>();
  await streamRepository.save(validRequests[0]);
  await streamRepository.save(validRequests[1]);
  await streamRepository.save(validRequests[2]);
  final streamStopwatch = Stopwatch()..start();
  await for (final request in streamRepository.watchAll()) {
    print(
      '[${streamStopwatch.elapsedMilliseconds} мс] '
      '$request',
    );
  }
  streamStopwatch.stop();
  print('Отримання звернень завершено');

  print('\nДемонстрація лінивості генератора:');
  print('Створення потоку');
  final lazyStream = streamRepository.watchAll();
  print('Потік створено, але підписка відсутня');
  await Future<void>.delayed(const Duration(seconds: 1));

  print('Минув час очікування: 1000 мс');
  print('Підписка на потік:');
  await for (final request in lazyStream) {
    print(request);
  }
  print('Роботу генератора завершено');

  print('\nДемонстрація StreamController:');
  final eventController = StreamController<RequestEvent>();
  print('Додавання подій до підписки');
  eventController.add(
    const RequestEvent(
      requestId: 3,
      oldStatus: 'Open',
      newStatus: 'InProgress',
    ),
  );

  eventController.add(
    const RequestEvent(
      requestId: 3,
      oldStatus: 'InProgress',
      newStatus: 'Closed',
    ),
  );

  eventController.add(
    const RequestEvent(
      requestId: 6,
      oldStatus: 'Open',
      newStatus: 'InProgress',
    ),
  );
  print('Додано три події');
  final closingFuture = eventController.close();
  print('Підписка на потік подій:');
  await for (final event in eventController.stream) {
    print(event);
  }
  await closingFuture;
  print('Отримання подій завершено');

  print('\nОтримання подій через listen():');
  final listenController = StreamController<RequestEvent>();
  final StreamSubscription<RequestEvent> subscription = listenController.stream
      .listen((event) {
        print('Отримано подію: $event');
      });

  listenController.add(
    const RequestEvent(
      requestId: 3,
      oldStatus: 'Open',
      newStatus: 'InProgress',
    ),
  );

  listenController.add(
    const RequestEvent(
      requestId: 3,
      oldStatus: 'InProgress',
      newStatus: 'Closed',
    ),
  );

  await Future<void>.delayed(const Duration(milliseconds: 500));
  print('Скасування підписки');
  await subscription.cancel();
  print('Додавання події після скасування підписки');
  listenController.add(
    const RequestEvent(
      requestId: 6,
      oldStatus: 'Open',
      newStatus: 'InProgress',
    ),
  );
  await listenController.close();
  print('Роботу контролера завершено');

  print('\nОбробка помилок у потоці:');
  print('\nВикористання await for:');
  try {
    await for (final event in createErrorStream()) {
      print('Отримано подію: $event');
    }
  } catch (error) {
    print('Перехоплено помилку: $error');
  }
  print('Роботу await for завершено');

  print('\nВикористання listen():');

  final streamCompleted = Completer<void>();
  final errorSubscription = createErrorStream().listen(
    (event) {
      print('Отримано подію: $event');
    },
    onError: (Object error) {
      print('Перехоплено помилку: $error');
    },
    onDone: () {
      print('Роботу listen() завершено');
      streamCompleted.complete();
    },
    cancelOnError: false,
  );

  await streamCompleted.future;
  await errorSubscription.cancel();

  print('\nПорівняння типів потоків:');
  print('\nПотік з одноразовою підпискою:');
  final singleController = StreamController<RequestEvent>();
  final singleSubscription = singleController.stream.listen((event) {
    print('Підписник №1: $event');
  });

  try {
    final secondSubscription = singleController.stream.listen((event) {
      print('Підписник №2: $event');
    });

    await secondSubscription.cancel();
  } catch (error) {
    print('Помилка повторної підписки: $error');
  }

  singleController.add(
    const RequestEvent(
      requestId: 3,
      oldStatus: 'Open',
      newStatus: 'InProgress',
    ),
  );
  await singleController.close();
  await singleSubscription.cancel();

  print('\nШирокомовний потік:');
  final broadcastController = StreamController<RequestEvent>.broadcast();

  final broadcastSubscription1 = broadcastController.stream.listen((event) {
    print('Підписник №1: $event');
  });

  final broadcastSubscription2 = broadcastController.stream.listen((event) {
    print('Підписник №2: $event');
  });

  broadcastController.add(
    const RequestEvent(
      requestId: 3,
      oldStatus: 'Open',
      newStatus: 'InProgress',
    ),
  );

  await broadcastController.close();
  await broadcastSubscription1.cancel();
  await broadcastSubscription2.cancel();

  print('Роботу широкомовного потоку завершено');

  Stream<RequestEvent> generateRequestEvents() async* {
    const events = [
      RequestEvent(requestId: 3, oldStatus: 'Open', newStatus: 'InProgress'),
      RequestEvent(requestId: 3, oldStatus: 'InProgress', newStatus: 'Closed'),
      RequestEvent(requestId: 6, oldStatus: 'Open', newStatus: 'InProgress'),
      RequestEvent(requestId: 6, oldStatus: 'InProgress', newStatus: 'Closed'),
      RequestEvent(requestId: 10, oldStatus: 'Open', newStatus: 'Closed'),
    ];

    for (final event in events) {
      await Future<void>.delayed(const Duration(milliseconds: 200));

      yield event;
    }
  }

  print('\nКонвеєр трансформації потоку:');
  final transformedStream = generateRequestEvents()
      .where((event) => event.newStatus == 'Closed')
      .map((event) => 'Звернення №${event.requestId} закрито')
      .take(2);

  await for (final message in transformedStream) {
    print(message);
  }
  print('Роботу конвеєра завершено');

  print('\nВиконання важких обчислень:');
  const limit = 2000000;
  print('\nСинхронне виконання:');
  final syncStopwatch = Stopwatch()..start();
  final syncResult = countPrimes(limit);
  syncStopwatch.stop();
  print('Кількість простих чисел: $syncResult');
  print(
    'Час виконання: '
    '${syncStopwatch.elapsedMilliseconds} мс',
  );

  print('\nВиконання через Isolate.run:');
  final isolateStopwatch = Stopwatch()..start();
  final isolateResult = await Isolate.run(() => countPrimes(limit));
  isolateStopwatch.stop();
  print('Кількість простих чисел: $isolateResult');
  print(
    'Час виконання: '
    '${isolateStopwatch.elapsedMilliseconds} мс',
  );
  print(
    'Результати збігаються: '
    '${syncResult == isolateResult}',
  );

  print('\nПеревірка глобальної змінної в ізолятах:');
  print('Початкове значення: $globalCounter');
  final isolateCounter = await Isolate.run(() {
    globalCounter = 100;
    print('Значення всередині ізоляту: $globalCounter');
    return globalCounter;
  });
  print('Значення, повернене ізолятом: $isolateCounter');
  print('Значення в основному ізоляті: $globalCounter');
}
