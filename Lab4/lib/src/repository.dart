import 'identifiable.dart';

/// Універсальний репозиторій для збереження обʼєктів у памʼяті.
class Repository<T extends Identifiable> {
  final Map<int, T> _items = {};

  /// Додає обʼєкт до репозиторію за його ідентифікатором.
  void add(T item) {
    _items[item.id] = item;
  }

  /// Знаходить обʼєкт за ідентифікатором.
  T? findById(int id) {
    return _items[id];
  }

  /// Повертає обʼєкти, які відповідають заданій умові.
  Iterable<T> where(bool Function(T) test) {
    return _items.values.where(test);
  }

  /// Повертає список усіх обʼєктів репозиторію.
  List<T> getAll() {
    return _items.values.toList();
  }

  /// Повертає загальну кількість збережених обʼєктів.
  int get count => _items.length;
}
