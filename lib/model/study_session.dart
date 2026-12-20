import 'assignment.dart';

class StudySession {
  final int id;
  final Assignment assignment;
  DateTime startDateTime;
  DateTime endDateTime;

  StudySession({
    required this.id,
    required this.assignment,
    required this.startDateTime,
    required this.endDateTime,
  });

  int get durationMinutes => endDateTime.difference(startDateTime).inMinutes;

  // A session ID is scoped to its parent assignment.
  bool hasSameIdAs(StudySession other) =>
      id == other.id && assignment.id == other.assignment.id;

  // Sessions are stored inside their assignment, so the link is implicit.
  Map<String, Object> toJson() => {
    'id': id,
    'start': startDateTime.toIso8601String(),
    'end': endDateTime.toIso8601String(),
  };

  factory StudySession.fromJson(
    Map<String, dynamic> json,
    Assignment assignment,
  ) => StudySession(
    id: json['id'] as int,
    assignment: assignment,
    startDateTime: DateTime.parse(json['start'] as String),
    endDateTime: DateTime.parse(json['end'] as String),
  );

  StudySession withAssignment(Assignment updated) => StudySession(
    id: id,
    assignment: updated,
    startDateTime: startDateTime,
    endDateTime: endDateTime,
  );
}
