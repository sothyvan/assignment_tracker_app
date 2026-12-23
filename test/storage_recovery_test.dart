import 'dart:async';

import 'package:assignment_tracker_app/main.dart';
import 'package:assignment_tracker_app/model/assignment.dart';
import 'package:assignment_tracker_app/service/assignment_store.dart';
import 'package:assignment_tracker_app/service/subject_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

final class TestStorage extends InMemorySharedPreferencesAsync {
  TestStorage() : super.empty();

  bool failNextRead = false;
  bool failNextWrite = false;
  Completer<void>? delayWrite;

  @override
  Future<String?> getString(String key, SharedPreferencesOptions options) {
    if (failNextRead) {
      failNextRead = false;
      throw StateError('Storage unavailable');
    }
    return super.getString(key, options);
  }

  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) async {
    await delayWrite?.future;
    if (failNextWrite) {
      failNextWrite = false;
      throw StateError('Storage full');
    }
    return super.setString(key, value, options);
  }
}

void main() {
  late TestStorage storage;
  setUp(() {
    storage = TestStorage();
    SharedPreferencesAsyncPlatform.instance = storage;
  });

  Future<void> launch(WidgetTester tester) async {
    await tester.pumpWidget(const AssignmentTrackerApp());
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  Future<AssignmentStore> saveEssay() async {
    final subjects = SubjectStore();
    final store = AssignmentStore(subjects);
    await store.add(
      Assignment(
        id: 1,
        title: 'Essay',
        subject: await subjects.add('History'),
        deadline: DateTime(2030),
      ),
    );
    return store;
  }

  testWidgets('retry after a temporary read failure restores the saved list', (
    tester,
  ) async {
    await saveEssay();
    storage.failNextRead = true;
    await launch(tester);
    expect(find.textContaining('assignments'), findsOneWidget);
    expect(find.text('Add'), findsNothing);
    await tap(tester, 'Retry');
    expect(find.text('Essay'), findsOneWidget);
  });

  for (final group in ['assignments', 'subjects', 'availability']) {
    testWidgets('invalid $group stay untouched through retry', (tester) async {
      await saveEssay();
      final prefs = SharedPreferencesAsync();
      final key = 'assignment_tracker.$group.v1';
      final original = await prefs.getString(key);
      const broken = 'malformed private content';
      await prefs.setString(key, broken);
      await launch(tester);
      expect(find.textContaining(group), findsOneWidget);
      expect(find.textContaining(broken), findsNothing);
      await tap(tester, 'Retry');
      expect(await prefs.getString(key), broken);
      expect(find.text('Add'), findsNothing);
      await prefs.setString(key, original ?? '[]');
      await tap(tester, 'Retry');
      expect(find.text('Essay'), findsOneWidget);
    });
  }

  testWidgets('invalid saved times cannot reach the weekly schedule', (
    tester,
  ) async {
    const key = 'assignment_tracker.availability.v1';
    const broken =
        '[{"id":1,"weekday":"monday","startMinutes":600,"endMinutes":500}]';
    await SharedPreferencesAsync().setString(key, broken);
    await launch(tester);
    expect(find.text('Retry'), findsOneWidget);
    expect(await SharedPreferencesAsync().getString(key), broken);
  });

  testWidgets('failed edit keeps draft and original until a successful retry', (
    tester,
  ) async {
    final store = await saveEssay();
    await launch(tester);
    await tap(tester, 'Essay');
    await tap(tester, 'Edit');
    await tester.enterText(find.byType(TextFormField).first, 'Updated essay');
    storage.failNextWrite = true;
    await tap(tester, 'Save');
    expect(find.textContaining('Could not save'), findsOneWidget);
    expect(find.text('Updated essay'), findsOneWidget);
    await store.load();
    expect(store.assignments.single.title, 'Essay');
    await tap(tester, 'Save');
    await store.load();
    expect(store.assignments.single.title, 'Updated essay');
  });

  testWidgets('failed creation can be retried without a duplicate', (
    tester,
  ) async {
    await launch(tester);
    await tap(tester, 'Add');
    await tester.enterText(find.byType(TextFormField).first, 'Draft');
    await tap(tester, '+ Add subject');
    await tester.enterText(find.byType(TextFormField), 'Math');
    await tap(tester, 'Save subject');
    await tap(tester, 'Select Deadline');
    await tap(tester, 'OK');
    await tap(tester, 'Done');
    storage.failNextWrite = true;
    await tap(tester, 'Save');
    expect(find.textContaining('Could not save'), findsOneWidget);
    expect(find.text('Draft'), findsOneWidget);
    final store = AssignmentStore(SubjectStore());
    await store.load();
    expect(store.assignments, isEmpty);
    await tap(tester, 'Save');
    await store.load();
    expect(store.assignments.single.title, 'Draft');
  });

  testWidgets('Back waits for availability save to finish', (tester) async {
    await SharedPreferencesAsync().setString(
      'assignment_tracker.availability.v1',
      '[{"id":1,"weekday":"monday","startMinutes":540,"endMinutes":600}]',
    );
    await launch(tester);
    await tap(tester, 'Availability');
    await tap(tester, 'Edit');
    storage.delayWrite = Completer<void>();
    await tap(tester, 'Save block');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Availability Block Form'), findsOneWidget);
    storage.delayWrite!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Weekly Availability'), findsOneWidget);
  });

  testWidgets('Back cannot hide a failed status change', (tester) async {
    await saveEssay();
    await launch(tester);
    await tap(tester, 'Essay');
    storage.delayWrite = Completer<void>();
    storage.failNextWrite = true;
    await tap(tester, 'Mark Completed');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Assignment Details'), findsOneWidget);
    storage.delayWrite!.complete();
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not save the change'), findsOneWidget);
    expect(find.text('Mark Completed'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Assignment List'), findsOneWidget);
  });

  testWidgets('Back waits for subject save to finish', (tester) async {
    await launch(tester);
    await tap(tester, 'Add');
    await tap(tester, '+ Add subject');
    await tester.enterText(find.byType(TextFormField), 'History');
    storage.delayWrite = Completer<void>();
    await tap(tester, 'Save subject');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Subject Form'), findsOneWidget);
    storage.delayWrite!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Assignment Form'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
  });

  test(
    'queued writes after a failed save are preserved exactly once',
    () async {
      final subjects = SubjectStore();
      storage.failNextWrite = true;
      final failed = expectLater(subjects.add('Failed'), throwsStateError);
      final first = subjects.add('Math');
      final second = subjects.add('History');
      await failed;
      await first;
      await second;
      final restored = SubjectStore();
      await restored.load(() => []);
      expect(restored.subjects.map((subject) => subject.name), [
        'Math',
        'History',
      ]);
    },
  );
}
