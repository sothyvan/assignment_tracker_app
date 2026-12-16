import 'subject.dart';
import 'assignment_status.dart';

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

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'subject': {'id': subject.id, 'name': subject.name},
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
      subject: Subject(
        id: subjectJson['id'] as int,
        name: subjectJson['name'] as String,
      ),
      description: json['description'] as String?,
      deadline: DateTime.parse(json['deadline'] as String),
      estimatedEffort: (json['estimatedEffort'] as num?)?.toDouble(),
      status: AssignmentStatus.values.byName(json['status'] as String),
    );
  }
}
