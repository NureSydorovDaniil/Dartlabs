import 'identifiable.dart';

class Repository<T extends Identifiable> {
  final Map<int, T> _items = {};

  void add(T item) {
    _items[item.id] = item;
  }

  T? findById(int id) {
    return _items[id];
  }

  Iterable<T> where(bool Function(T) test) {
    return _items.values.where(test);
  }

  List<T> getAll() {
    return _items.values.toList();
  }

  int get count => _items.length;
}
