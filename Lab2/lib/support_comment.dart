import 'identifiable.dart';
import 'timed_entity.dart';

class SupportComment extends TimedEntity
    with AgeCalculation
    implements Identifiable {
  @override
  final int id;
  final int requestId;
  final String author;
  final String text;

  @override
  final DateTime createdAt;

  const SupportComment({
    required this.id,
    required this.requestId,
    required this.author,
    required this.text,
    required this.createdAt,
  });
}
