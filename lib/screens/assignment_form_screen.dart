import 'package:flutter/material.dart';

import '../model/assignment.dart';
import '../model/assignment_status.dart';
import '../model/subject.dart';
import '../service/subject_store.dart';
import '../utils/date_formatters.dart';
import '../widgets/shared/confirm_delete_dialog.dart';
import '../widgets/shared/date_time_field.dart';
import '../widgets/shared/duration_field.dart';
import '../widgets/shared/form_action_bar.dart';
import '../widgets/shared/status_message_section.dart';
import 'subject_form_screen.dart';

class AssignmentFormScreen extends StatefulWidget {
  const AssignmentFormScreen({
    super.key,
    required this.subjectStore,
    required this.onSave,
    this.item,
    this.requiredForPlanning = false,
  });

  final Assignment? item;
  final Future<void> Function(Assignment) onSave;
  final SubjectStore subjectStore;
  final bool requiredForPlanning;

  @override
  State<AssignmentFormScreen> createState() => _AssignmentFormScreenState();
}

class _AssignmentFormScreenState extends State<AssignmentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  Subject? _subject;
  DateTime? _deadline;
  Duration? _effort;
  String? _saveError;
  bool _saving = false;
  bool _submitted = false;
  bool _deletingSubject = false;

  bool get _missingRequiredEffort =>
      widget.requiredForPlanning && _effort == null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _titleController = TextEditingController(text: item?.title ?? '');
    final effortMinutes = item?.estimatedMinutes ?? 0;
    if (effortMinutes > 0) _effort = Duration(minutes: effortMinutes);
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
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _submitted = true;
      _saveError = null;
    });
    final valid = _formKey.currentState!.validate();
    if (!valid || _deadline == null || _subject == null) return;
    if (_missingRequiredEffort) return;

    final description = _descriptionController.text.trim();
    final effortMinutes = _effort?.inMinutes;
    final assignment = Assignment(
      id: widget.item?.id ?? DateTime.now().microsecondsSinceEpoch,
      title: _titleController.text.trim(),
      subject: _subject!,
      description: description.isEmpty ? null : description,
      deadline: _deadline!,
      estimatedEffort: effortMinutes == null
          ? null
          : effortMinutes / Duration.minutesPerHour,
      status: widget.item?.status ?? AssignmentStatus.pending,
    );
    setState(() => _saving = true);
    try {
      await widget.onSave(assignment);
      if (mounted) Navigator.of(context).pop(assignment);
    } catch (error) {
      if (!mounted) return;
      _saveError = error is FormatException
          ? error.message
          : 'Could not save the assignment. Please try again.';
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _addSubject() async {
    final saved = await Navigator.of(context).push<Subject>(
      MaterialPageRoute<Subject>(
        builder: (_) => SubjectFormScreen(subjectStore: widget.subjectStore),
      ),
    );
    if (saved != null && mounted) setState(() => _subject = saved);
  }

  Future<void> _deleteSubject() async {
    final subject = _subject;
    if (subject == null || _deletingSubject) return;
    final messenger = ScaffoldMessenger.of(context);
    final error = widget.subjectStore.validateDelete(subject);
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
      return;
    }

    final confirmed = await ConfirmDeleteDialog.show(
      context,
      title: 'Delete Subject',
      itemLabel: subject.name,
      message: 'This subject will be removed from your saved subjects.',
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deletingSubject = true);
    try {
      await widget.subjectStore.delete(subject);
      if (!mounted) return;
      setState(() => _subject = null);
      messenger.showSnackBar(const SnackBar(content: Text('Subject deleted.')));
    } on FormatException catch (error) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(error.message)));
      }
    } catch (_) {
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Could not delete the subject. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _deletingSubject = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving && !_deletingSubject,
    child: Scaffold(
      appBar: AppBar(title: const Text('Assignment Form')),
      body: AbsorbPointer(
        absorbing: _saving,
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  children: [
                    if (widget.requiredForPlanning) ...[
                      const StatusMessageSection(
                        title: 'Estimated effort needed for planning',
                        message: 'Enter estimated effort to plan study time.',
                      ),
                      const SizedBox(height: 8),
                    ],
                    Text(
                      'Title',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _titleController,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Enter an assignment title.'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Subject',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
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
                      onChanged: _deletingSubject
                          ? null
                          : (value) => setState(() => _subject = value),
                      validator: (value) =>
                          value == null ? 'Enter a subject name.' : null,
                    ),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        TextButton(
                          onPressed: _subject == null || _deletingSubject
                              ? null
                              : _deleteSubject,
                          child: const Text('Delete subject'),
                        ),
                        TextButton(
                          onPressed: _deletingSubject ? null : _addSubject,
                          child: const Text('+ Add subject'),
                        ),
                      ],
                    ),
                    DateTimeField(
                      label: 'Deadline',
                      value: _deadline,
                      pickerMode: DateTimePickerMode.dateTime,
                      onChanged: (value) => setState(() {
                        _deadline = value;
                        _saveError = null;
                      }),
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
                    DurationField(
                      value: _effort,
                      onChanged: (value) => setState(() {
                        _effort = value;
                        _saveError = null;
                      }),
                      allowClear: !widget.requiredForPlanning,
                      errorText: _submitted && _missingRequiredEffort
                          ? 'Enter estimated effort to plan study time.'
                          : null,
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
              if (_saveError != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    _saveError!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              FormActionBar(
                saveLabel: 'Save',
                onSave: _deletingSubject ? null : _save,
                onCancel: _deletingSubject
                    ? null
                    : () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
