/// Представляє подію зміни статусу звернення.
class RequestEvent {
  /// Ідентифікатор звернення, якого стосується подія.
  final int requestId;

  /// Попередній статус звернення.
  final String oldStatus;

  /// Новий статус звернення.
  final String newStatus;

  /// Створює подію зміни статусу звернення.
  const RequestEvent({
    required this.requestId,
    required this.oldStatus,
    required this.newStatus,
  });

  @override
  String toString() {
    return 'Звернення №$requestId: $oldStatus -> $newStatus';
  }
}
