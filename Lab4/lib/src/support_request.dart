import 'request_priority.dart';
import 'identifiable.dart';
import 'timed_entity.dart';
import 'request_state.dart';

/// Представляє звернення до служби підтримки.
class SupportRequest extends TimedEntity
    with AgeCalculation
    implements Identifiable {
  @override
  final int id;

  /// Ім’я клієнта.
  final String client;

  /// Тема звернення.
  final String topic;

  /// Пріоритет звернення.
  final String priority;

  /// Поточний статус звернення.
  final String status;

  @override
  final DateTime createdAt;

  /// Дата закриття звернення.
  final DateTime? closedAt;

  /// Створює звернення із заданими характеристиками.
  const SupportRequest({
    required this.id,
    required this.client,
    required this.topic,
    required this.priority,
    required this.status,
    required this.createdAt,
    this.closedAt,
  });
  static final Map<String, SupportRequest> _cache = {};

  /// Створює або повертає кешований обʼєкт звернення.
  factory SupportRequest.cached(String line) {
    return _cache.putIfAbsent(line, () => SupportRequest.fromCsv(line));
  }

  /// Створює звернення на основі текстового запису CSV.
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

  /// Повертає обʼєкт поточного стану звернення.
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

  /// Повертає рівень пріоритету у вигляді значення RequestPriority.
  RequestPriority? get priorityType => RequestPriority.fromLabel(priority);

  /// Визначає, чи є звернення закритим.
  bool get isClosed => status == 'Closed';

  /// Повертає тривалість обробки звернення у днях.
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

  /// Перетворює обʼєкт звернення на структуру даних JSON.
  Map<String, Object?> toJson() {
    return {
      'id': id,
      'client': client,
      'topic': topic,
      'priority': priority,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
      'closedAt': closedAt?.toIso8601String(),
    };
  }

  /// Створює обʼєкт звернення на основі JSON-даних.
  factory SupportRequest.fromJson(Map<String, Object?> json) {
    return SupportRequest(
      id: json['id'] as int,
      client: json['client'] as String,
      topic: json['topic'] as String,
      priority: json['priority'] as String,
      status: json['status'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      closedAt: json['closedAt'] == null
          ? null
          : DateTime.parse(json['closedAt'] as String),
    );
  }
}
