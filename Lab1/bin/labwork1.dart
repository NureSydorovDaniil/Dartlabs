typedef SupportRequest = ({
  int id,
  String client,
  String topic,
  String priority,
  String status,
  DateTime createdAt,
  DateTime? closedAt,
});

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

({SupportRequest? request, String? error}) parseLine(String line) {
  final fields = line.split(';');

  if (fields.length != 7) {
    return (request: null, error: 'Невірна кількість полів');
  }

  final id = int.tryParse(fields[0]);

  if (id == null) {
    return (request: null, error: 'Номер звернення не є числом');
  }

  final createdAt = DateTime.tryParse(fields[5]);

  if (createdAt == null) {
    return (request: null, error: 'Невірна дата створення');
  }

  final closedAt = fields[6].isEmpty ? null : DateTime.tryParse(fields[6]);

  if (fields[6].isNotEmpty && closedAt == null) {
    return (request: null, error: 'Невірна дата закриття');
  }

  return (
    request: (
      id: id,
      client: fields[1],
      topic: fields[2],
      priority: fields[3],
      status: fields[4],
      createdAt: createdAt,
      closedAt: closedAt,
    ),
    error: null,
  );
}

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

List<SupportRequest> filterHighPriority(List<SupportRequest> requests) {
  return requests.where((request) => request.priority == 'High').toList();
}

List<String> getRequestTopics(List<SupportRequest> requests) {
  return requests.map((request) => '${request.id}. ${request.topic}').toList();
}

int calculateTotalClosingDays(List<SupportRequest> requests) {
  return requests
      .where((request) => request.closedAt != null)
      .map((request) => request.closedAt!.difference(request.createdAt).inDays)
      .fold<int>(0, (sum, days) => sum + days);
}

double calculateAverageClosingDays(List<SupportRequest> requests) {
  final closedCount = requests
      .where((request) => request.closedAt != null)
      .length;

  if (closedCount == 0) {
    return 0.0;
  }

  return calculateTotalClosingDays(requests) / closedCount;
}

Map<String, List<SupportRequest>> groupByStatus(List<SupportRequest> requests) {
  final groups = <String, List<SupportRequest>>{};
  for (final request in requests) {
    groups.putIfAbsent(request.status, () => <SupportRequest>[]).add(request);
  }
  return groups;
}

Map<String, int> countByStatus(Map<String, List<SupportRequest>> groups) {
  return groups.map(
    (status, items) =>
        MapEntry(status, items.fold<int>(0, (count, request) => count + 1)),
  );
}

List<SupportRequest> sortByPriority(
  List<SupportRequest> requests, {
  bool ascending = true,
}) {
  const priorityOrder = {'Low': 1, 'Medium': 2, 'High': 3};

  final sorted = [...requests];
  sorted.sort((a, b) {
    final comparison = priorityOrder[a.priority]!.compareTo(
      priorityOrder[b.priority]!,
    );
    return ascending ? comparison : -comparison;
  });
  return sorted;
}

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

bool Function(SupportRequest) createPriorityFilter(String priority) {
  return (SupportRequest request) {
    return request.priority == priority;
  };
}

final clientPattern = RegExp(
  r'^(?<firstName>[А-ЯІЇЄҐ][а-яіїєґ]+)\s+'
  r'(?<lastName>[А-ЯІЇЄҐ][а-яіїєґ]+)$',
);

bool validateClientName(String client) {
  return clientPattern.hasMatch(client);
}

String maskClientName(String client) {
  return client.replaceAllMapped(clientPattern, (match) {
    final regMatch = match as RegExpMatch;

    final firstName = regMatch.namedGroup('firstName')!;
    final lastName = regMatch.namedGroup('lastName')!;

    final maskedLastName = lastName[0] + '*' * (lastName.length - 1);

    return '$firstName $maskedLastName';
  });
}

int calculateRequestAge(SupportRequest request, DateTime currentDate) {
  final Duration age = currentDate.difference(request.createdAt);

  return age.inDays;
}

int calculateProcessingDays(SupportRequest request, DateTime currentDate) {
  final endDate = request.closedAt ?? currentDate;
  final Duration duration = endDate.difference(request.createdAt);

  return duration.inDays;
}

void main() {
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
  final SupportRequest testRequest = (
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
}
