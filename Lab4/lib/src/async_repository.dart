import 'identifiable.dart';

/// Універсальний асинхронний репозиторій для обʼєктів з ідентифікаторами.
class AsyncRepository<T extends Identifiable> {
  final Map<int, T> _items = {};

  /// Повертає кількість обʼєктів у репозиторії.
  int get count => _items.length;

  /// Асинхронно завантажує обʼєкт за його ідентифікатором.
  Future<T?> load(int id) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));

    return _items[id];
  }

  /// Асинхронно зберігає обʼєкт у репозиторії.
  Future<void> save(T item) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));

    _items[item.id] = item;
  }

  /// Асинхронно видаляє обʼєкт та повідомляє про результат.
  Future<bool> delete(int id) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));

    return _items.remove(id) != null;
  }

  /// Асинхронно повертає список усіх збережених обʼєктів.
  Future<List<T>> loadAll() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));

    return _items.values.toList();
  }

  /// Повертає асинхронний потік збережених обʼєктів.
  Stream<T> watchAll() async* {
    print('Асинхронний генератор розпочав роботу');

    for (final item in _items.values) {
      await Future<void>.delayed(const Duration(milliseconds: 500));

      yield item;
    }
  }
}
