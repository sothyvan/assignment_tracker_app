import 'package:flutter/material.dart';

import '../widgets/shared/form_action_bar.dart';

class SubjectFormScreen extends StatefulWidget {
  const SubjectFormScreen({super.key});

  @override
  State<SubjectFormScreen> createState() => _SubjectFormScreenState();
}

class _SubjectFormScreenState extends State<SubjectFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Subject Form')),
    body: Column(
      children: [
        Expanded(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              children: [
                const Text('Subject name'),
                TextFormField(
                  controller: _nameController,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a subject name.'
                      : null,
                ),
              ],
            ),
          ),
        ),
        const Divider(height: 1, color: Colors.black),
        Padding(
          padding: const EdgeInsets.all(8),
          child: FormActionBar(
            saveLabel: 'Save subject',
            onSave: () {
              if (!_formKey.currentState!.validate()) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Subject save will be connected to local storage.',
                  ),
                ),
              );
            },
            onCancel: () => Navigator.of(context).pop(),
          ),
        ),
      ],
    ),
  );
}
