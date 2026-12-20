import 'assignment_status.dart';
import 'subject.dart';

class Assignment {
  final int id;
  String title;
  final Subject subject;
  String? description;
  DateTime deadline;
  double? estimatedEffort;
  AssignmentStatus status;

  Assignment({
    required this.id,
    required this.title,
    required this.subject,
    this.description,
    required this.deadline,
    this.estimatedEffort,
    this.status = AssignmentStatus.pending,
  });

  int? get estimatedMinutes {
    final hours = estimatedEffort;
    return hours == null ? null : (hours * Duration.minutesPerHour).round();
  }

  Assignment withStatus(AssignmentStatus newStatus) => Assignment(
    id: id,
    title: title,
    subject: subject,
    description: description,
    deadline: deadline,
    estimatedEffort: estimatedEffort,
    status: newStatus,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'subject': subject.toJson(),
    'description': description,
    'deadline': deadline.toIso8601String(),
    'estimatedEffort': estimatedEffort,
    'status': status.name,
  };

  factory Assignment.fromJson(Map<String, dynamic> json) {
    final subjectJson = json['subject'] as Map<String, dynamic>;
    return Assignment(
      id: json['id'] as int,
      title: json['title'] as String,
      subject: Subject.fromJson(subjectJson),
      description: json['description'] as String?,
      deadline: DateTime.parse(json['deadline'] as String),
      estimatedEffort: (json['estimatedEffort'] as num?)?.toDouble(),
      status: AssignmentStatus.values.byName(json['status'] as String),
    );
  }
}
