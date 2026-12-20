import 'package:flutter/material.dart';

import '../model/assignment.dart';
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
  final _assignmentStore = AssignmentStore();
  final _subjectStore = SubjectStore();
  final _availabilityStore = AvailabilityStore();
  int _selectedIndex = 0;
  bool _isLoading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      await _assignmentStore.load();
      await _subjectStore.load(_assignmentStore.assignmentSubjects);
      await _availabilityStore.load();
      if (!mounted) return;
      setState(() => _isLoading = false);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _refreshAfter(Future<void> write) async {
    await write;
    _refresh();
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
          onBook: (session) => _refreshAfter(
            _assignmentStore.bookSession(session, _availabilityStore.blocks),
          ),
          onBooked: () {
            setState(() => _selectedIndex = 2);
            Navigator.of(context).popUntil((route) => route.isFirst);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Study session saved.')),
            );
          },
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
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Could not load saved data: $_loadError'),
        ),
      );
    }
    final pages = [
      AssignmentListScreen(
        subjectStore: _subjectStore,
        assignments: _assignmentStore.assignments,
        onAssignmentAdded: (item) => _refreshAfter(_assignmentStore.add(item)),
        onAssignmentUpdated: (item) =>
            _refreshAfter(_assignmentStore.update(item)),
        onAssignmentDeleted: (id) => _refreshAfter(_assignmentStore.delete(id)),
        onPlan: _openPlanning,
        onViewSessions: _viewSessions,
      ),
      AvailabilityScreen(store: _availabilityStore),
      _studyPlan(),
    ];

    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180);
    return IndexedStack(
      index: _selectedIndex,
      children: [
        for (var index = 0; index < pages.length; index++)
          AnimatedOpacity(
            duration: duration,
            curve: Curves.easeOut,
            opacity: index == _selectedIndex ? 1 : 0,
            child: pages[index],
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: _buildBody(context)),
      bottomNavigationBar: AppBottomNavigation(
        currentIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
      ),
    );
  }
}
