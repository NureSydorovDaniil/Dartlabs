import 'identifiable.dart';
import 'timed_entity.dart';

/// Представляє коментар до звернення служби підтримки.
class SupportComment extends TimedEntity
    with AgeCalculation
    implements Identifiable {
  @override
  final int id;

  /// Ідентифікатор звернення, до якого належить коментар.
  final int requestId;

  /// Імʼя автора коментаря.
  final String author;

  /// Текст коментаря.
  final String text;

  @override
  final DateTime createdAt;

  /// Створює коментар із заданими характеристиками.
  const SupportComment({
    required this.id,
    required this.requestId,
    required this.author,
    required this.text,
    required this.createdAt,
  });
}
