abstract class TimedEntity {
  const TimedEntity();

  DateTime get createdAt;
}

mixin AgeCalculation on TimedEntity {
  int get ageInDays {
    return DateTime.now().difference(createdAt).inDays;
  }
}
