import 'package:flutter/material.dart';

import '../widgets/shared/form_action_bar.dart';
import '../widgets/shared/date_time_field.dart';
import '../widgets/shared/status_message_section.dart';
import 'assignment_list_screen.dart';
import 'subject_form_screen.dart';

class AssignmentFormScreen extends StatefulWidget {
  const AssignmentFormScreen({
    super.key,
    this.item,
    this.isEditing = false,
    this.requiredForPlanning = false,
  });

  final AssignmentPreview? item;
  final bool isEditing;
  final bool requiredForPlanning;

  @override
  State<AssignmentFormScreen> createState() => _AssignmentFormScreenState();
}

class _AssignmentFormScreenState extends State<AssignmentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  String _subject = 'History';

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(
      text: widget.item?.title ?? 'History essay',
    );
    _subject = widget.item?.subject ?? 'History';
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Assignment save will be connected to local storage.'),
      ),
    );
  }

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
                  decoration: const InputDecoration(),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter an assignment title.'
                      : null,
                ),
                const SizedBox(height: 7),
                const Text('Subject'),
                DropdownButtonFormField<String>(
                  initialValue: _subject,
                  decoration: const InputDecoration(),
                  items: const [
                    DropdownMenuItem(value: 'History', child: Text('History')),
                    DropdownMenuItem(value: 'Biology', child: Text('Biology')),
                    DropdownMenuItem(
                      value: 'Statistics',
                      child: Text('Statistics'),
                    ),
                    DropdownMenuItem(
                      value: 'Literature',
                      child: Text('Literature'),
                    ),
                  ],
                  onChanged: (value) =>
                      setState(() => _subject = value ?? _subject),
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
                  value: DateTime(2026, 12, 4, 17),
                  pickerMode: DateTimePickerMode.dateTime,
                  onChanged: _ignoreDateChange,
                  displayValue: widget.item?.dueDate ?? 'Fri, 4 Dec at 5:00 PM',
                ),
                const SizedBox(height: 7),
                const Text('Estimated effort (optional)'),
                TextFormField(
                  initialValue: widget.requiredForPlanning
                      ? ''
                      : '${widget.item?.effortMinutes ?? 120}',
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    hintText: '120',
                    suffixText: 'min',
                  ),
                ),
                const SizedBox(height: 7),
                const Text('Description (optional)'),
                TextFormField(
                  initialValue:
                      widget.item?.description ??
                      'Compare two primary sources.',
                  decoration: const InputDecoration(
                    hintText: 'Compare two primary sources.',
                  ),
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

void _ignoreDateChange(DateTime? value) {}
