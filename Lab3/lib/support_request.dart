import 'request_priority.dart';
import 'identifiable.dart';
import 'timed_entity.dart';
import 'request_state.dart';

class const SupportRequest({
  @override required final int id,
  required final String client,
  required final String topic,
  required final String priority,
  required final String status,
  @override required final DateTime createdAt,
  final DateTime? closedAt,
}) extends TimedEntity with AgeCalculation implements Identifiable {
  static final Map<String, SupportRequest> _cache = {};

  factory SupportRequest.cached(String line) {
    return _cache.putIfAbsent(line, () => SupportRequest.fromCsv(line));
  }

  SupportRequest.fromCsv(String line) : this._fromFields(line.split(';'));

  SupportRequest._fromFields(List<String> fields)
    : this(
        id: _parseId(fields),
        client: fields[1],
        topic: fields[2],
        priority: fields[3],
        status: fields[4],
        createdAt: _parseCreatedAt(fields[5]),
        closedAt: _parseClosedAt(fields[6]),
      );

  static int _parseId(List<String> fields) {
    if (fields.length != 7) {
      throw const FormatException('Невірна кількість полів');
    }

    final id = int.tryParse(fields[0]);

    if (id == null) {
      throw const FormatException('Номер звернення не є числом');
    }

    return id;
  }

  static DateTime _parseCreatedAt(String value) {
    final date = DateTime.tryParse(value);

    if (date == null) {
      throw const FormatException('Невірна дата створення');
    }

    return date;
  }

  static DateTime? _parseClosedAt(String value) {
    if (value.isEmpty) {
      return null;
    }

    final date = DateTime.tryParse(value);

    if (date == null) {
      throw const FormatException('Некоректна дата закриття');
    }

    return date;
  }

  RequestState get state {
    switch (status) {
      case 'Open':
        return const OpenState();

      case 'InProgress':
        return const InProgressState();

      case 'Closed':
        return const ClosedState();

      default:
        throw StateError('Невідомий статус: $status');
    }
  }

  RequestPriority? get priorityType => RequestPriority.fromLabel(priority);

  bool get isClosed => status == 'Closed';

  int get processingDays =>
      (closedAt ?? DateTime.now()).difference(createdAt).inDays;

  @override
  String toString() {
    return '$id | $client | $topic | $priority | $status';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SupportRequest &&
            id == other.id &&
            client == other.client &&
            topic == other.topic &&
            priority == other.priority &&
            status == other.status &&
            createdAt == other.createdAt &&
            closedAt == other.closedAt;
  }

  @override
  int get hashCode =>
      Object.hash(id, client, topic, priority, status, createdAt, closedAt);
}
