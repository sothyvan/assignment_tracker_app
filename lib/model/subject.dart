import 'assignment.dart';

class Subject {
  final int id;
  String name;
  final List<Assignment> assignments;

  Subject({required this.id, required this.name, List<Assignment>? assignments})
    : assignments = assignments ?? [];

  Map<String, Object> toJson() => {'id': id, 'name': name};

  factory Subject.fromJson(Map<String, dynamic> json) =>
      Subject(id: json['id'] as int, name: json['name'] as String);

  void addAssignment(Assignment assignment) {
    assignments.add(assignment);
  }

  void removeAssignment(Assignment assignment) {
    assignments.remove(assignment);
  }
}
