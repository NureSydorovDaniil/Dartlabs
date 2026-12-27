/// Визначає доступні рівні пріоритету звернень.
enum RequestPriority {
  /// Низький рівень пріоритету.
  low('Low', 1),

  /// Середній рівень пріоритету.
  medium('Medium', 2),

  /// Високий рівень пріоритету.
  high('High', 3);

  /// Текстове позначення рівня пріоритету.
  final String label;

  /// Числова вага рівня пріоритету.
  final int weight;

  const RequestPriority(this.label, this.weight);

  /// Повертає текстовий опис рівня пріоритету.
  String describe() {
    return switch (this) {
      RequestPriority.low => 'Низький пріоритет',
      RequestPriority.medium => 'Середній пріоритет',
      RequestPriority.high => 'Високий пріоритет',
    };
  }

  /// Визначає рівень пріоритету за його текстовим позначенням.
  static RequestPriority? fromLabel(String label) {
    for (final priority in RequestPriority.values) {
      if (priority.label == label) {
        return priority;
      }
    }

    return null;
  }
}
