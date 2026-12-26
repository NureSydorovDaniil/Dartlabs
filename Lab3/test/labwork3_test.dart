import 'dart:async';

import 'package:test/test.dart';
import 'package:labwork3/async_repository.dart';
import 'package:labwork3/support_request.dart';
import 'package:labwork3/request_event.dart';

void main() {
  late AsyncRepository<SupportRequest> repository;
  late SupportRequest request1;
  late SupportRequest request2;

  setUp(() {
    repository = AsyncRepository<SupportRequest>();

    request1 = SupportRequest.fromCsv(
      '1;Іван Петренко;Помилка авторизації;High;Open;2026-12-01;',
    );

    request2 = SupportRequest.fromCsv(
      '2;Олена Коваль;Відновлення пароля;Medium;Open;2026-12-02;',
    );
  });

  group('Асинхронний репозиторій', () {
    test('Збереження та завантаження звернення', () async {
      await repository.save(request1);

      final result = await repository.load(1);

      expect(result, equals(request1));
    });

    test('Завантаження неіснуючого звернення', () async {
      final result = await repository.load(999);

      expect(result, isNull);
    });

    test('Видалення існуючого звернення', () async {
      await repository.save(request1);

      final result = await repository.delete(1);

      expect(result, isTrue);
      expect(await repository.load(1), isNull);
    });

    test('Видалення неіснуючого звернення', () async {
      final result = await repository.delete(999);

      expect(result, isFalse);
    });

    test('Завантаження всіх звернень', () async {
      await repository.save(request1);
      await repository.save(request2);

      final result = await repository.loadAll();

      expect(result, equals([request1, request2]));
    });

    test('Перевірка кількості звернень', () async {
      await repository.save(request1);
      await repository.save(request2);

      expect(repository.count, equals(2));
    });
  });

  group('Асинхронні потоки', () {
    test('Перевірка порядку отримання звернень', () async {
      await repository.save(request1);
      await repository.save(request2);

      await expectLater(
        repository.watchAll(),
        emitsInOrder([request1, request2, emitsDone]),
      );
    });

    test('Перевірка помилки в потоці подій', () async {
      final controller = StreamController<RequestEvent>();

      const event1 = RequestEvent(
        requestId: 1,
        oldStatus: 'Open',
        newStatus: 'InProgress',
      );

      const event2 = RequestEvent(
        requestId: 1,
        oldStatus: 'InProgress',
        newStatus: 'Closed',
      );

      final expectation = expectLater(
        controller.stream,
        emitsInOrder([event1, emitsError(isA<Exception>()), event2, emitsDone]),
      );

      controller.add(event1);

      controller.addError(Exception('Помилка обробки події'));

      controller.add(event2);

      await controller.close();
      await expectation;
    });
  });
}
