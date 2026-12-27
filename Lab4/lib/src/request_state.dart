/// Базовий клас для представлення можливих станів звернення.
sealed class RequestState {
  const RequestState();

  /// Повертає текстовий опис поточного стану.
  String describe();
}

/// Представляє стан відкритого звернення.
final class OpenState extends RequestState {
  /// Створює стан відкритого звернення.
  const OpenState();
  @override
  String describe() {
    return 'Звернення відкрите та очікує обробки';
  }
}

/// Представляє стан звернення, яке перебуває в обробці.
final class InProgressState extends RequestState {
  /// Створює стан звернення в обробці.
  const InProgressState();
  @override
  String describe() {
    return 'Звернення перебуває в обробці';
  }
}

/// Представляє стан закритого звернення.
final class ClosedState extends RequestState {
  /// Створює стан закритого звернення.
  const ClosedState();
  @override
  String describe() {
    return 'Звернення успішно закрите';
  }
}

/// Представляє стан скасованого звернення.
final class CancelledState extends RequestState {
  /// Створює стан скасованого звернення.
  const CancelledState();
  @override
  String describe() {
    return 'Звернення скасовано';
  }
}

/// Визначає дію відповідно до поточного стану звернення.
String getStateAction(RequestState state) {
  return switch (state) {
    OpenState() => 'Передати звернення на обробку',
    InProgressState() => 'Продовжити обробку звернення',
    ClosedState() => 'Перемістити звернення до архіву',
    CancelledState() => 'Припинити обробку звернення',
  };
}
