/// Базовий клас для сутностей, які мають дату створення.
abstract class TimedEntity {
  /// Створює базову сутність із часовими характеристиками.
  const TimedEntity();

  /// Повертає дату створення сутності.
  DateTime get createdAt;
}

/// Додає можливість обчислення віку сутності.
mixin AgeCalculation on TimedEntity {
  /// Повертає кількість днів від моменту створення сутності.
  int get ageInDays {
    return DateTime.now().difference(createdAt).inDays;
  }
}
