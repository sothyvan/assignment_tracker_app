import 'package:flutter/material.dart';

import '../service/subject_store.dart';
import '../widgets/shared/form_action_bar.dart';
import '../widgets/shared/preview_widgets.dart';

class SubjectFormScreen extends StatefulWidget {
  const SubjectFormScreen({super.key, required this.subjectStore});

  final SubjectStore subjectStore;

  @override
  State<SubjectFormScreen> createState() => _SubjectFormScreenState();
}

class _SubjectFormScreenState extends State<SubjectFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  bool _saving = false;

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final saved = await widget.subjectStore.add(_nameController.text);
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop(saved);
      }
    } on FormatException {
      if (mounted) _formKey.currentState!.validate();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save the subject. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      PopScope(canPop: !_saving, child: _buildForm(context));

  Widget _buildForm(BuildContext context) => Scaffold(
    appBar: pageHeader(context, 'Subject Form'),
    body: Column(
      children: [
        Expanded(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              children: [
                Text(
                  'Subject name',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    hintText: 'Enter subject name',
                  ),
                  readOnly: _saving,
                  validator: widget.subjectStore.validateName,
                ),
              ],
            ),
          ),
        ),
        FormActionBar(
          saveLabel: 'Save subject',
          onSave: _saving ? null : _save,
          onCancel: _saving ? null : () => Navigator.of(context).pop(),
        ),
      ],
    ),
  );
}
