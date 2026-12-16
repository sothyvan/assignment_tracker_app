import 'package:flutter/material.dart';

import '../model/assignment.dart';
import '../model/assignment_status.dart';
import '../model/subject.dart';
import '../utils/date_formatters.dart';
import '../widgets/shared/date_time_field.dart';
import '../widgets/shared/form_action_bar.dart';
import '../widgets/shared/status_message_section.dart';
import 'subject_form_screen.dart';

class AssignmentFormScreen extends StatefulWidget {
  const AssignmentFormScreen({
    super.key,
    this.item,
    this.isEditing = false,
    this.requiredForPlanning = false,
  });

  final Assignment? item;
  final bool isEditing;
  final bool requiredForPlanning;

  @override
  State<AssignmentFormScreen> createState() => _AssignmentFormScreenState();
}

class _AssignmentFormScreenState extends State<AssignmentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _effortController;
  late final TextEditingController _descriptionController;
  String? _subjectName;
  DateTime? _deadline;
  bool _submitted = false;

  static const _subjects = ['History', 'Biology', 'Statistics', 'Literature'];

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _titleController = TextEditingController(text: item?.title ?? '');
    _effortController = TextEditingController(
      text: item?.estimatedEffort == null
          ? ''
          : '${(item!.estimatedEffort! * 60).round()}',
    );
    _descriptionController = TextEditingController(
      text: item?.description ?? '',
    );
    _subjectName = item?.subject.name;
    _deadline = item?.deadline;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _effortController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _save() {
    setState(() => _submitted = true);
    final valid = _formKey.currentState!.validate();
    if (!valid || _deadline == null || _subjectName == null) return;

    final effortText = _effortController.text.trim();
    final effortMinutes = effortText.isEmpty ? null : int.parse(effortText);
    final subjectId = _subjectId(_subjectName!);
    final assignment = Assignment(
      id: widget.item?.id ?? DateTime.now().microsecondsSinceEpoch,
      title: _titleController.text.trim(),
      subject: Subject(id: subjectId, name: _subjectName!),
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      deadline: _deadline!,
      estimatedEffort: effortMinutes == null ? null : effortMinutes / 60,
      status: widget.item?.status ?? AssignmentStatus.pending,
    );
    Navigator.of(context).pop(assignment);
  }

  int _subjectId(String name) => switch (name) {
    'History' => 1,
    'Biology' => 2,
    'Statistics' => 3,
    'Literature' => 4,
    _ => name.hashCode.abs(),
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Assignment Form')),
    body: Form(
      key: _formKey,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              children: [
                if (widget.requiredForPlanning)
                  const StatusMessageSection(
                    title: 'Estimated effort needed for planning',
                    message: 'Enter estimated effort to plan study time.',
                  ),
                if (widget.requiredForPlanning) const SizedBox(height: 8),
                const Text('Title'),
                TextFormField(
                  controller: _titleController,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter an assignment title.'
                      : null,
                ),
                const SizedBox(height: 7),
                const Text('Subject'),
                DropdownButtonFormField<String>(
                  initialValue: _subjectName,
                  decoration: const InputDecoration(),
                  items: [
                    ..._subjects.map(
                      (subject) => DropdownMenuItem(
                        value: subject,
                        child: Text(subject),
                      ),
                    ),
                    if (_subjectName != null &&
                        !_subjects.contains(_subjectName))
                      DropdownMenuItem(
                        value: _subjectName,
                        child: Text(_subjectName!),
                      ),
                  ],
                  onChanged: (value) => setState(() => _subjectName = value),
                  validator: (value) => value == null || value.isEmpty
                      ? 'Enter a subject name.'
                      : null,
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const SubjectFormScreen(),
                      ),
                    ),
                    child: const Text('+ Add subject'),
                  ),
                ),
                DateTimeField(
                  label: 'Deadline',
                  value: _deadline,
                  pickerMode: DateTimePickerMode.dateTime,
                  onChanged: (value) => setState(() => _deadline = value),
                  errorText: _submitted && _deadline == null
                      ? 'Choose a deadline.'
                      : null,
                  displayValue: _deadline == null
                      ? null
                      : formatDueDate(_deadline!),
                ),
                const SizedBox(height: 7),
                const Text('Estimated effort (optional)'),
                TextFormField(
                  controller: _effortController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(suffixText: 'min'),
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    if (text.isEmpty && widget.requiredForPlanning) {
                      return 'Enter estimated effort to plan study time.';
                    }
                    if (text.isEmpty) return null;
                    final minutes = int.tryParse(text);
                    if (minutes == null || minutes <= 0) {
                      return 'Enter a number of minutes greater than zero.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 7),
                const Text('Description (optional)'),
                TextFormField(
                  controller: _descriptionController,
                  minLines: 1,
                  maxLines: 3,
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Colors.black),
          Padding(
            padding: const EdgeInsets.all(8),
            child: FormActionBar(
              saveLabel: 'Save',
              onSave: _save,
              onCancel: () => Navigator.of(context).pop(),
            ),
          ),
        ],
      ),
    ),
  );
}
