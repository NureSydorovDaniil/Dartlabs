import 'identifiable.dart';

class AsyncRepository<T extends Identifiable> {
  final Map<int, T> _items = {};
  int get count => _items.length;

  Future<T?> load(int id) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));

    return _items[id];
  }

  Future<void> save(T item) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));

    _items[item.id] = item;
  }

  Future<bool> delete(int id) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));

    return _items.remove(id) != null;
  }

  Future<List<T>> loadAll() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));

    return _items.values.toList();
  }

  Stream<T> watchAll() async* {
    print('Асинхронний генератор розпочав роботу');

    for (final item in _items.values) {
      await Future<void>.delayed(const Duration(milliseconds: 500));

      yield item;
    }
  }
}
