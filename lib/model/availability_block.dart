enum Weekday { monday, tuesday, wednesday, thursday, friday, saturday, sunday }

extension WeekdayLabel on Weekday {
  String get label => name[0].toUpperCase() + name.substring(1);
}

class AvailabilityBlock {
  final int id;
  Weekday dayOfWeek;
  Duration startTime;
  Duration endTime;

  AvailabilityBlock({
    required this.id,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
  });

  Map<String, Object> toJson() => {
    'id': id,
    'weekday': dayOfWeek.name,
    'startMinutes': startTime.inMinutes,
    'endMinutes': endTime.inMinutes,
  };

  factory AvailabilityBlock.fromJson(Map<String, dynamic> json) =>
      AvailabilityBlock(
        id: json['id'] as int,
        dayOfWeek: Weekday.values.byName(json['weekday'] as String),
        startTime: Duration(minutes: json['startMinutes'] as int),
        endTime: Duration(minutes: json['endMinutes'] as int),
      );
}
