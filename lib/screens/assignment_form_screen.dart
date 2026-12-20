import 'package:flutter/material.dart';

import '../model/assignment.dart';
import '../model/assignment_status.dart';
import '../model/subject.dart';
import '../service/subject_store.dart';
import '../utils/date_formatters.dart';
import '../widgets/shared/date_time_field.dart';
import '../widgets/shared/form_action_bar.dart';
import '../widgets/shared/status_message_section.dart';
import 'subject_form_screen.dart';

enum _EffortUnit { minutes, hours }

class AssignmentFormScreen extends StatefulWidget {
  const AssignmentFormScreen({
    super.key,
    required this.subjectStore,
    this.item,
    this.isEditing = false,
    this.requiredForPlanning = false,
  });

  final Assignment? item;
  final SubjectStore subjectStore;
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
  Subject? _subject;
  DateTime? _deadline;
  bool _submitted = false;
  _EffortUnit _effortUnit = _EffortUnit.minutes;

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
    if (item != null) {
      _subject = widget.subjectStore.findByName(item.subject.name);
    }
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
    if (!valid || _deadline == null || _subject == null) return;

    final effortMinutes = _effortInMinutes(_effortController.text.trim());
    final assignment = Assignment(
      id: widget.item?.id ?? DateTime.now().microsecondsSinceEpoch,
      title: _titleController.text.trim(),
      subject: _subject!,
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      deadline: _deadline!,
      estimatedEffort: effortMinutes == null ? null : effortMinutes / 60,
      status: widget.item?.status ?? AssignmentStatus.pending,
    );
    Navigator.of(context).pop(assignment);
  }

  int? _effortInMinutes(String text) {
    if (_effortUnit == _EffortUnit.minutes) {
      final minutes = int.tryParse(text);
      return minutes != null && minutes > 0 ? minutes : null;
    }

    final hours = double.tryParse(text);
    if (hours == null || !hours.isFinite || hours <= 0) return null;
    final minutes = hours * 60;
    if (!minutes.isFinite || minutes < 1) return null;
    return minutes.round();
  }

  void _changeEffortUnit(_EffortUnit? unit) {
    if (unit == null || unit == _effortUnit) return;
    final minutes = _effortInMinutes(_effortController.text.trim());
    setState(() {
      _effortUnit = unit;
      if (minutes != null) {
        _effortController.text = unit == _EffortUnit.minutes
            ? minutes.toString()
            : (minutes / 60)
                  .toStringAsFixed(6)
                  .replaceFirst(RegExp(r'\.?0+$'), '');
      }
    });
  }

  Future<void> _addSubject() async {
    final saved = await Navigator.of(context).push<Subject>(
      MaterialPageRoute<Subject>(
        builder: (_) => SubjectFormScreen(subjectStore: widget.subjectStore),
      ),
    );
    if (saved != null && mounted) setState(() => _subject = saved);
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
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              children: [
                if (widget.requiredForPlanning)
                  const StatusMessageSection(
                    title: 'Estimated effort needed for planning',
                    message: 'Enter estimated effort to plan study time.',
                  ),
                if (widget.requiredForPlanning) const SizedBox(height: 8),
                Text('Title', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _titleController,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter an assignment title.'
                      : null,
                ),
                const SizedBox(height: 16),
                Text('Subject', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 6),
                DropdownButtonFormField<Subject>(
                  initialValue: _subject,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.book_outlined, size: 20),
                  ),
                  items: [
                    for (final subject in widget.subjectStore.subjects)
                      DropdownMenuItem(
                        value: subject,
                        child: Text(subject.name),
                      ),
                  ],
                  onChanged: (value) => setState(() => _subject = value),
                  validator: (value) =>
                      value == null ? 'Enter a subject name.' : null,
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _addSubject,
                    child: const Text('+ Add subject'),
                  ),
                ),
                DateTimeField(
                  label: 'Deadline',
                  value: _deadline,
                  pickerMode: DateTimePickerMode.dateTime,
                  useTimeWheel: true,
                  onChanged: (value) => setState(() => _deadline = value),
                  errorText: _submitted && _deadline == null
                      ? 'Choose a deadline.'
                      : null,
                  displayValue: _deadline == null
                      ? null
                      : formatDueDate(_deadline!),
                ),
                const SizedBox(height: 16),
                Text(
                  widget.requiredForPlanning
                      ? 'Estimated effort'
                      : 'Estimated effort (optional)',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _effortController,
                        keyboardType: TextInputType.numberWithOptions(
                          decimal: _effortUnit == _EffortUnit.hours,
                        ),
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.schedule_outlined, size: 20),
                        ),
                        validator: (value) {
                          final text = value?.trim() ?? '';
                          if (text.isEmpty) {
                            return widget.requiredForPlanning
                                ? 'Enter estimated effort to plan study time.'
                                : null;
                          }
                          if (_effortInMinutes(text) == null) {
                            return _effortUnit == _EffortUnit.minutes
                                ? 'Enter a number of minutes greater than zero.'
                                : 'Enter hours equal to at least one minute.';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 124,
                      child: DropdownButtonFormField<_EffortUnit>(
                        initialValue: _effortUnit,
                        isExpanded: true,
                        items: const [
                          DropdownMenuItem(
                            value: _EffortUnit.minutes,
                            child: Text('Minutes'),
                          ),
                          DropdownMenuItem(
                            value: _EffortUnit.hours,
                            child: Text('Hours'),
                          ),
                        ],
                        onChanged: _changeEffortUnit,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Description (optional)',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _descriptionController,
                  minLines: 1,
                  maxLines: 3,
                ),
              ],
            ),
          ),
          const Divider(height: 1),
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
