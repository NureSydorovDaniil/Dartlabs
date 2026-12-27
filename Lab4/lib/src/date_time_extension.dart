/// Розширює клас DateTime можливістю форматування дати.
extension DateTimeFormatting on DateTime {
  /// Повертає дату у форматі день, місяць та рік.
  String get formattedDate {
    final formattedDay = day.toString().padLeft(2, '0');
    final formattedMonth = month.toString().padLeft(2, '0');

    return '$formattedDay.$formattedMonth.$year';
  }
}
