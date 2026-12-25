extension DateTimeFormatting on DateTime {
  String get formattedDate {
    final formattedDay = day.toString().padLeft(2, '0');
    final formattedMonth = month.toString().padLeft(2, '0');

    return '$formattedDay.$formattedMonth.$year';
  }
}
