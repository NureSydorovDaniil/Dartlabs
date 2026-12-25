enum RequestPriority {
  low('Low', 1),
  medium('Medium', 2),
  high('High', 3);

  final String label;
  final int weight;

  const RequestPriority(this.label, this.weight);

  String describe() {
    return switch (this) {
      RequestPriority.low => 'Низький пріоритет',
      RequestPriority.medium => 'Середній пріоритет',
      RequestPriority.high => 'Високий пріоритет',
    };
  }

  static RequestPriority? fromLabel(String label) {
    for (final priority in RequestPriority.values) {
      if (priority.label == label) {
        return priority;
      }
    }

    return null;
  }
}
