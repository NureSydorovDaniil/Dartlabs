class RequestEvent {
  final int requestId;
  final String oldStatus;
  final String newStatus;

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
