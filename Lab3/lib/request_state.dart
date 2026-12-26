sealed class RequestState {
  const RequestState();
  String describe();
}

final class OpenState extends RequestState {
  const OpenState();
  @override
  String describe() {
    return 'Звернення відкрите та очікує обробки';
  }
}

final class InProgressState extends RequestState {
  const InProgressState();
  @override
  String describe() {
    return 'Звернення перебуває в обробці';
  }
}

final class ClosedState extends RequestState {
  const ClosedState();
  @override
  String describe() {
    return 'Звернення успішно закрите';
  }
}

final class CancelledState extends RequestState {
  const CancelledState();
  @override
  String describe() {
    return 'Звернення скасовано';
  }
}

String getStateAction(RequestState state) {
  return switch (state) {
    OpenState() => 'Передати звернення на обробку',
    InProgressState() => 'Продовжити обробку звернення',
    ClosedState() => 'Перемістити звернення до архіву',
    CancelledState() => 'Припинити обробку звернення',
  };
}
