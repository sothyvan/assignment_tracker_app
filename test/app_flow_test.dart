import 'package:assignment_tracker_app/main.dart';
import 'package:assignment_tracker_app/model/assignment.dart';
import 'package:assignment_tracker_app/model/availability_block.dart';
import 'package:assignment_tracker_app/service/subject_store.dart';
import 'package:assignment_tracker_app/service/assignment_store.dart';
import 'package:assignment_tracker_app/service/availability_store.dart';
import 'package:assignment_tracker_app/screens/assignment_list_screen.dart';
import 'package:flutter/cupertino.dart' show CupertinoPicker;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

Future<void> tapLabel(WidgetTester tester, String label) async {
  final target = find.text(label);
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> selectFilter(WidgetTester tester, String label) async {
  final button = find.descendant(
    of: find.bySubtype<SegmentedButton<dynamic>>(),
    matching: find.text(label),
  );
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> addHistoryEssay() async {
  final subjects = SubjectStore();
  await AssignmentStore(subjects).add(
    Assignment(
      id: 1,
      title: 'History essay',
      subject: await subjects.add('History'),
      deadline: DateTime.now().add(const Duration(days: 2)),
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('small phone keeps form actions above the keyboard', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const AssignmentTrackerApp());
    await tester.pumpAndSettle();
    await tapLabel(tester, 'Add');
    await tester.enterText(find.byType(TextFormField).first, 'Field report');
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(find.text('Save')).dy, lessThan(308));
    await tapLabel(tester, 'Save');
    expect(find.text('Enter a subject name.'), findsOneWidget);
    await tapLabel(tester, 'Cancel');
    expect(find.text('Assignment List'), findsOneWidget);
  });

  testWidgets('planning requests effort and reports zero available minutes', (
    tester,
  ) async {
    await addHistoryEssay();
    await tester.pumpWidget(const AssignmentTrackerApp());
    await tester.pumpAndSettle();
    await tapLabel(tester, 'History essay');
    await tapLabel(tester, 'Plan Study Time');
    expect(find.text('Estimated effort needed for planning'), findsOneWidget);
    await tapLabel(tester, 'Save');
    expect(find.text('Assignment Form'), findsOneWidget);
    await tapLabel(tester, 'Select estimated effort');
    final hours = tester.widget<CupertinoPicker>(
      find.byType(CupertinoPicker).first,
    );
    hours.scrollController!.jumpToItem(1);
    await tester.pumpAndSettle();
    await tapLabel(tester, 'Done');
    await tapLabel(tester, 'Save');
    expect(find.text('Study Planning'), findsOneWidget);
    expect(find.text('60 min'), findsOneWidget);
    expect(find.text('0 min'), findsOneWidget);
    expect(find.textContaining('60 minutes short'), findsOneWidget);
    final book = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Book a session'),
    );
    expect(book.onPressed, isNull);
  });

  testWidgets(
    'create, cancel deletion and remove the only availability block',
    (tester) async {
      await tester.pumpWidget(const AssignmentTrackerApp());
      await tester.pumpAndSettle();
      await tapLabel(tester, 'Availability');
      await tapLabel(tester, 'Add');
      await tapLabel(tester, 'Save block');
      expect(find.textContaining('Choose a start time'), findsOneWidget);
      await tapLabel(tester, 'Select Start time');
      await tapLabel(tester, 'Done');
      await tapLabel(tester, 'Select End time');
      await tapLabel(tester, 'End of day (24:00)');
      await tapLabel(tester, 'Save block');
      final availability = AvailabilityStore(AssignmentStore(SubjectStore()));
      await availability.load();
      expect(availability.blocks.single.endTime.inMinutes, 1440);
      await tapLabel(tester, 'Delete');
      await tapLabel(tester, 'Cancel');
      expect(find.text('Edit'), findsOneWidget);
      await tapLabel(tester, 'Delete');
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      await availability.load();
      expect(availability.blocks, isEmpty);
      expect(find.text('Edit'), findsNothing);
    },
  );

  testWidgets(
    'edit availability, book the first hour and extend it to midnight',
    (tester) async {
      final subjects = SubjectStore();
      final store = AssignmentStore(subjects);
      final availability = AvailabilityStore(store);
      final today = DateTime.now();
      final start = DateTime(today.year, today.month, today.day + 1, 22);
      final midnight = DateTime(start.year, start.month, start.day + 1);
      await store.add(
        Assignment(
          id: 1,
          title: 'Night study',
          subject: await subjects.add('Math'),
          deadline: midnight,
          estimatedEffort: 2,
        ),
      );
      await availability.save(
        day: Weekday.values[start.weekday - 1],
        start: const Duration(hours: 22),
        end: const Duration(hours: 23, minutes: 30),
      );
      await tester.pumpWidget(const AssignmentTrackerApp());
      await tester.pumpAndSettle();
      await tapLabel(tester, 'Availability');
      await tapLabel(tester, 'Edit');
      await tester.tap(find.byIcon(Icons.schedule_outlined).last);
      await tester.pumpAndSettle();
      await tapLabel(tester, 'End of day (24:00)');
      await tapLabel(tester, 'Save block');
      await availability.load();
      expect(availability.blocks.single.endTime.inMinutes, 1440);
      expect(find.textContaining('24:00'), findsOneWidget);
      await tapLabel(tester, 'Assignments');
      await tapLabel(tester, 'Night study');
      await tapLabel(tester, 'Plan Study Time');
      await tapLabel(tester, 'Book a session');
      await tapLabel(tester, 'Save session');
      await store.load();
      expect(store.sessions.single.startDateTime, start);
      expect(store.sessions.single.durationMinutes, 60);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tapLabel(tester, 'Edit');
      await tester.tap(find.byIcon(Icons.schedule_outlined).last);
      await tester.pumpAndSettle();
      await tapLabel(tester, 'End of day (24:00)');
      expect(find.text('24:00'), findsOneWidget);
      await tapLabel(tester, 'Save session');
      await store.load();
      expect(store.sessions.single.durationMinutes, 120);
      expect(store.sessions.single.endDateTime, midnight);
    },
  );

  testWidgets(
    'list refreshes priority and overdue badges on successive ticks',
    (tester) async {
      await addHistoryEssay();
      await tester.pumpWidget(const AssignmentTrackerApp());
      await tester.pumpAndSettle();
      final list = tester.widget<AssignmentListScreen>(
        find.byType(AssignmentListScreen),
      );
      final essay = list.assignments.single;
      expect(find.text('Not Set'), findsOneWidget);

      // Pump advances timers, but DateTime.now() still uses the real clock.
      essay.estimatedEffort = 1;
      await tester.pump(const Duration(minutes: 1));
      expect(find.text('Medium priority'), findsOneWidget);
      expect(find.text('Overdue'), findsNothing);

      essay.deadline = DateTime.now().subtract(const Duration(hours: 1));
      await tester.pump(const Duration(minutes: 1));
      expect(find.text('High priority'), findsOneWidget);
      expect(find.text('Overdue'), findsOneWidget);

      essay.deadline = DateTime.now().add(const Duration(days: 5));
      await tester.pump(const Duration(minutes: 1));
      expect(find.text('Low priority'), findsOneWidget);
      expect(find.text('Overdue'), findsNothing);
    },
  );

  testWidgets('list and details refresh overdue labels without a tap', (
    tester,
  ) async {
    await addHistoryEssay();
    await tester.pumpWidget(const AssignmentTrackerApp());
    await tester.pumpAndSettle();
    final list = tester.widget<AssignmentListScreen>(
      find.byType(AssignmentListScreen),
    );
    final essay = list.assignments.single;
    expect(find.text('Overdue'), findsNothing);
    expect(find.text('Not Set'), findsOneWidget);
    essay.deadline = DateTime(2001);
    await tester.pump(const Duration(minutes: 1));
    expect(find.text('Overdue'), findsOneWidget);
    expect(find.text('High priority'), findsOneWidget);
    await tapLabel(tester, 'History essay');
    expect(find.text('Overdue'), findsWidgets);
    essay.deadline = DateTime(2099);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.text('Overdue'), findsNothing);
  });

  testWidgets('first launch explains how to add an assignment', (tester) async {
    await tester.pumpWidget(const AssignmentTrackerApp());
    await tester.pumpAndSettle();
    expect(
      find.text('No assignments yet. Tap Add to get started.'),
      findsOneWidget,
    );
  });

  testWidgets('cancel or confirm deleting the selected subject', (
    tester,
  ) async {
    await tester.pumpWidget(const AssignmentTrackerApp());
    await tester.pumpAndSettle();
    await tapLabel(tester, 'Add');
    expect(find.text('Enter assignment title'), findsOneWidget);
    expect(find.text('Select a subject'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'Soil survey');
    await tapLabel(tester, '+ Add subject');
    expect(find.text('Enter subject name'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'Geography');
    await tapLabel(tester, 'Save subject');
    await tapLabel(tester, 'Delete subject');
    expect(find.text('Delete Subject'), findsOneWidget);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel').last);
    await tester.pumpAndSettle();
    expect(find.text('Geography'), findsOneWidget);
    await tapLabel(tester, 'Delete subject');
    await tapLabel(tester, 'Delete');
    expect(find.text('Subject deleted.'), findsOneWidget);
    expect(find.text('Geography'), findsNothing);
    expect(find.text('Soil survey'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tapLabel(tester, 'Save');
    expect(find.text('Enter a subject name.'), findsOneWidget);
  });

  testWidgets('editing an assignment protects its saved subject', (
    tester,
  ) async {
    await addHistoryEssay();
    await tester.pumpWidget(const AssignmentTrackerApp());
    await tester.pumpAndSettle();
    await tapLabel(tester, 'History essay');
    await tapLabel(tester, 'Edit');
    await tapLabel(tester, 'Delete subject');
    expect(find.text('Delete Subject'), findsNothing);
    expect(find.textContaining('linked assignments'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
  });

  testWidgets(
    'list orders by priority and filters update after edit and deletion',
    (tester) async {
      final subjects = SubjectStore();
      final store = AssignmentStore(subjects);
      final now = DateTime.now();
      final subject = await subjects.add('History');
      for (final (id, title, hours) in [
        (1, 'Low task', 100),
        (2, 'High task', 5),
        (3, 'Medium task', 50),
      ]) {
        await store.add(
          Assignment(
            id: id,
            title: title,
            subject: subject,
            deadline: now.add(Duration(hours: hours)),
            estimatedEffort: 1,
          ),
        );
      }
      await tester.pumpWidget(const AssignmentTrackerApp());
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('High task')).dy,
        lessThan(tester.getTopLeft(find.text('Medium task')).dy),
      );
      expect(
        tester.getTopLeft(find.text('Medium task')).dy,
        lessThan(tester.getTopLeft(find.text('Low task')).dy),
      );
      await selectFilter(tester, 'Completed');
      expect(find.text('No assignments match this filter.'), findsOneWidget);
      await selectFilter(tester, 'Pending');
      await tapLabel(tester, 'High task');
      await tapLabel(tester, 'Edit');
      await tester.enterText(find.byType(TextFormField).first, 'Revised task');
      await tapLabel(tester, 'Save');
      await tapLabel(tester, 'Revised task');
      await tapLabel(tester, 'Delete');
      await tapLabel(tester, 'Cancel');
      expect(find.text('Assignment Details'), findsOneWidget);
      await tapLabel(tester, 'Delete');
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Revised task'), findsNothing);
      await store.load();
      expect(store.assignments.map((a) => a.id), [1, 3]);
    },
  );

  testWidgets(
    'create with a custom subject, complete, filter, and reopen after restart',
    (tester) async {
      await addHistoryEssay();
      await tester.pumpWidget(const AssignmentTrackerApp());
      await tester.pumpAndSettle();
      await tapLabel(tester, 'Add');
      await tapLabel(tester, 'Save');
      expect(find.text('Enter an assignment title.'), findsOneWidget);
      expect(find.text('Enter a subject name.'), findsOneWidget);
      expect(find.text('Choose a deadline.'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).first, 'Soil survey');
      await tapLabel(tester, '+ Add subject');
      await tester.enterText(find.byType(TextFormField), 'Geography');
      await tapLabel(tester, 'Save subject');
      expect(find.text('Geography'), findsOneWidget);
      await tapLabel(tester, 'Select Deadline');
      await tapLabel(tester, 'OK');
      await tapLabel(tester, 'Done');
      await tapLabel(tester, 'Save');
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tapLabel(tester, 'Soil survey');
      await tapLabel(tester, 'Mark Completed');
      expect(find.text('Overdue'), findsNothing);
      expect(find.text('None'), findsOneWidget);
      final plan = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Plan Study Time'),
      );
      expect(plan.onPressed, isNull);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, 800));
      await tester.pumpAndSettle();
      await selectFilter(tester, 'Completed');
      expect(find.text('Soil survey'), findsOneWidget);
      expect(find.text('History essay'), findsNothing);
      await selectFilter(tester, 'All');
      expect(find.text('History essay'), findsOneWidget);
      expect(find.text('Soil survey'), findsOneWidget);
      await selectFilter(tester, 'Pending');
      expect(find.text('History essay'), findsOneWidget);
      expect(find.text('Soil survey'), findsNothing);
      await selectFilter(tester, 'Completed');
      await tapLabel(tester, 'Availability');
      await tapLabel(tester, 'Assignments');
      expect(find.text('History essay'), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const AssignmentTrackerApp());
      await tester.pumpAndSettle();
      await tapLabel(tester, 'Soil survey');
      await tapLabel(tester, 'Reopen as Pending');
      expect(find.text('Overdue'), findsWidgets);
      expect(find.text('High'), findsOneWidget);
      expect(find.text('Mark Completed'), findsOneWidget);
    },
  );

  testWidgets(
    'book from details, edit on Study Plan and delete from saved sessions',
    (tester) async {
      final today = DateTime.now();
      final start = DateTime(today.year, today.month, today.day + 1, 9);
      final subjects = SubjectStore();
      final store = AssignmentStore(subjects);
      await store.add(
        Assignment(
          id: 42,
          title: 'Lab report',
          subject: await subjects.add('Biology'),
          deadline: start.add(const Duration(minutes: 45)),
          estimatedEffort: 1,
        ),
      );
      final availability = AvailabilityStore(store);
      await availability.save(
        day: Weekday.values[start.weekday - 1],
        start: const Duration(hours: 9),
        end: const Duration(hours: 11),
      );
      await tester.pumpWidget(const AssignmentTrackerApp());
      await tester.pumpAndSettle();
      await tapLabel(tester, 'Lab report');
      await tapLabel(tester, 'Plan Study Time');
      expect(find.textContaining('15 minutes short'), findsOneWidget);
      await tapLabel(tester, 'Book a session');
      await tapLabel(tester, 'Save session');
      expect(find.text('Study session saved.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tapLabel(tester, 'Edit');
      await tapLabel(tester, 'Save session');
      await store.load();
      expect(store.sessions.single.durationMinutes, 45);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tapLabel(tester, 'Assignments');
      await tapLabel(tester, 'Lab report');
      await tapLabel(tester, 'Edit');
      final clear = find.byTooltip('Clear estimated effort');
      await tester.ensureVisible(clear);
      await tester.pumpAndSettle();
      await tester.tap(clear);
      await tester.pumpAndSettle();
      await tapLabel(tester, 'Save');
      expect(find.textContaining('45 minutes booked'), findsOneWidget);
      await tapLabel(tester, 'Cancel');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tapLabel(tester, 'Availability');
      await tapLabel(tester, 'Delete');
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('conflicts with a study session'),
        findsOneWidget,
      );
      await availability.load();
      expect(availability.blocks, hasLength(1));
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tapLabel(tester, 'Assignments');
      await tapLabel(tester, 'Lab report');
      await tapLabel(tester, 'View saved sessions');
      await tapLabel(tester, 'Delete');
      await tapLabel(tester, 'Cancel');
      expect(find.text('Lab report'), findsOneWidget);
      await tapLabel(tester, 'Delete');
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(find.text('No saved study sessions.'), findsOneWidget);
      await store.load();
      expect(store.sessions, isEmpty);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tapLabel(tester, 'Plan Study Time');
      expect(find.text('45 min'), findsOneWidget);
      expect(find.text('60 min'), findsOneWidget);
    },
  );
}
