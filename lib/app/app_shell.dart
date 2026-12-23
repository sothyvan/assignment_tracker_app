import 'package:flutter/material.dart';

import '../model/assignment.dart';
import '../model/study_session.dart';
import '../screens/assignment_list_screen.dart';
import '../screens/availability_screen.dart';
import '../screens/study_plan_screen.dart';
import '../screens/study_planning_screen.dart';
import '../service/assignment_store.dart';
import '../service/availability_store.dart';
import '../service/subject_store.dart';
import '../widgets/shared/app_bottom_navigation.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final _subjectStore = SubjectStore();
  late final _assignmentStore = AssignmentStore(_subjectStore);
  late final _availabilityStore = AvailabilityStore(_assignmentStore);
  int _selectedIndex = 0;
  bool _isLoading = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    if (_isLoading) return;
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    String collection = 'assignments and study sessions';
    try {
      await _assignmentStore.load();
      collection = 'weekly availability';
      await _availabilityStore.load();
      // Load subjects last because older assignments may need their subjects saved.
      collection = 'subjects';
      await _subjectStore.load(_assignmentStore.getAssignmentSubjects);
    } catch (error) {
      final invalid =
          error is FormatException ||
          error is TypeError ||
          error is ArgumentError;
      _loadError = invalid
          ? 'There is a problem with your saved $collection. Retry reads the records again without deleting them.'
          : 'Could not load your $collection. Check your device storage and try again.';
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _addAssignment(Assignment assignment) async {
    await _assignmentStore.add(assignment);
    _refresh();
  }

  Future<void> _updateAssignment(Assignment assignment) async {
    await _assignmentStore.update(assignment);
    _refresh();
  }

  Future<void> _deleteAssignment(int id) async {
    await _assignmentStore.delete(id);
    _refresh();
  }

  Future<void> _bookSession(StudySession session) async {
    await _assignmentStore.bookSession(session, _availabilityStore.blocks);
    _refresh();
  }

  void _showStudyPlan() {
    setState(() => _selectedIndex = 2);
    Navigator.of(context).popUntil((route) => route.isFirst);
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Study session saved.')));
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _openPlanning(Assignment assignment) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => StudyPlanningScreen(
          assignment: assignment,
          blocks: _availabilityStore.blocks,
          sessions: _assignmentStore.sessions,
          onBook: _bookSession,
          onBooked: _showStudyPlan,
        ),
      ),
    );
  }

  StudyPlanScreen _studyPlan({int? assignmentId}) => StudyPlanScreen(
    store: _assignmentStore,
    availabilityStore: _availabilityStore,
    onChanged: _refresh,
    assignmentId: assignmentId,
  );

  void _viewSessions(Assignment assignment) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _studyPlan(assignmentId: assignment.id),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.black),
      );
    }
    if (_loadError != null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text(
                'Could not open saved data',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Text(_loadError!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(onPressed: _loadData, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }
    final pages = [
      AssignmentListScreen(
        subjectStore: _subjectStore,
        assignments: _assignmentStore.assignments,
        onAssignmentAdded: _addAssignment,
        onAssignmentUpdated: _updateAssignment,
        onAssignmentDeleted: _deleteAssignment,
        onPlan: _openPlanning,
        onViewSessions: _viewSessions,
      ),
      AvailabilityScreen(store: _availabilityStore),
      _studyPlan(),
    ];

    // Keep each tab alive so its filter and scroll position survive tab changes.
    final tabs = <Widget>[];
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    for (int i = 0; i < pages.length; i++) {
      tabs.add(
        AnimatedOpacity(
          opacity: i == _selectedIndex ? 1 : 0,
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          child: pages[i],
        ),
      );
    }
    return IndexedStack(index: _selectedIndex, children: tabs);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: _buildBody(context)),
      bottomNavigationBar: _isLoading || _loadError != null
          ? null
          : AppBottomNavigation(
              currentIndex: _selectedIndex,
              onDestinationSelected: (index) =>
                  setState(() => _selectedIndex = index),
            ),
    );
  }
}
