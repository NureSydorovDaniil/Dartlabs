Future<void> failedOperation() async {
  await Future<void>.delayed(const Duration(milliseconds: 500));

  throw Exception('Помилка асинхронної операції');
}

Future<void> main() async {
  print('Виконання операції без await:');

  try {
    // ignore: unawaited_futures
    failedOperation();

    print('Асинхронну операцію викликано');
  } catch (error) {
    print('Помилку перехоплено: $error');
  }

  print('Блок try/catch завершено');

  await Future<void>.delayed(const Duration(seconds: 1));
}
