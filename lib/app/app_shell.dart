import 'package:flutter/material.dart';

import '../model/assignment.dart';
import '../screens/assignment_list_screen.dart';
import '../screens/availability_screen.dart';
import '../screens/study_plan_screen.dart';
import '../service/assignment_store.dart';
import '../service/subject_store.dart';
import '../widgets/shared/app_bottom_navigation.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final _assignmentStore = AssignmentStore();
  final _subjectStore = SubjectStore();
  int _selectedIndex = 0;
  bool _isLoading = true;
  String? _loadError;
  List<Assignment> _assignments = [];

  @override
  void initState() {
    super.initState();
    _loadAssignments();
  }

  Future<void> _loadAssignments() async {
    try {
      await _assignmentStore.load();
      await _subjectStore.load(
        _assignmentStore.assignments.map((a) => a.subject),
      );
      if (!mounted) return;
      setState(() {
        _assignments = _assignmentStore.assignments;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _addAssignment(Assignment assignment) async {
    await _assignmentStore.add(assignment);
    if (mounted) setState(() => _assignments = _assignmentStore.assignments);
  }

  Future<void> _updateAssignment(Assignment assignment) async {
    await _assignmentStore.update(assignment);
    if (mounted) setState(() => _assignments = _assignmentStore.assignments);
  }

  Future<void> _deleteAssignment(int id) async {
    await _assignmentStore.delete(id);
    if (mounted) setState(() => _assignments = _assignmentStore.assignments);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      AssignmentListScreen(
        subjectStore: _subjectStore,
        assignments: _assignments,
        onAssignmentAdded: _addAssignment,
        onAssignmentUpdated: _updateAssignment,
        onAssignmentDeleted: _deleteAssignment,
      ),
      const AvailabilityScreen(),
      const StudyPlanScreen(),
    ];

    return Scaffold(
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: Colors.black),
              )
            : _loadError != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Could not load assignments: $_loadError'),
                ),
              )
            : IndexedStack(
                index: _selectedIndex,
                children: [
                  for (var index = 0; index < pages.length; index++)
                    AnimatedOpacity(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 180),
                      curve: Curves.easeOut,
                      opacity: index == _selectedIndex ? 1 : 0,
                      child: pages[index],
                    ),
                ],
              ),
      ),
      bottomNavigationBar: AppBottomNavigation(
        currentIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
      ),
    );
  }
}
