import 'package:assignment_tracker_app/widgets/shared/preview_widgets.dart';
import 'package:assignment_tracker_app/main.dart';
import 'package:assignment_tracker_app/model/assignment_priority.dart';
import 'package:assignment_tracker_app/widgets/shared/priority_badge.dart';
import 'package:assignment_tracker_app/widgets/shared/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  testWidgets('status and priority labels have independent outlined fills', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              StatusBadge(label: 'Pending'),
              StatusBadge(label: 'Completed', tone: StatusTone.completed),
              StatusBadge(label: 'Overdue', tone: StatusTone.overdue),
              PriorityBadge(priority: AssignmentPriority.high),
              PriorityBadge(priority: AssignmentPriority.medium),
              PriorityBadge(priority: AssignmentPriority.low, shortLabel: true),
              PriorityBadge(priority: AssignmentPriority.notSet),
            ],
          ),
        ),
      ),
    );
    for (final entry in {
      'Pending': 0xfffff9f0,
      'Completed': 0xff86dea0,
      'Overdue': 0xffff6b6b,
      'High priority': 0xffffaa5b,
      'Medium priority': 0xffffe58a,
      'Low': 0xff8ed9f5,
      'Not Set': 0xffe5e5e5,
    }.entries) {
      final box =
          tester
                  .widget<DecoratedBox>(
                    find
                        .ancestor(
                          of: find.text(entry.key),
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      expect(box.color, Color(entry.value), reason: entry.key);
      expect(box.border, isNotNull);
    }
  });
  testWidgets(
    'filters and active navigation remain highlighted on a narrow phone',
    (tester) async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(const AssignmentTrackerApp());
      await tester.pumpAndSettle();
      final nav = find.byType(NavigationBar);
      for (final label in ['Assignments', 'Availability', 'Study Plan']) {
        final text = find.descendant(of: nav, matching: find.text(label));
        expect(
          tester.getRect(nav).contains(tester.getRect(text).bottomCenter),
          isTrue,
          reason: label,
        );
      }
      await tester.tap(find.text('Pending'));
      await tester.pumpAndSettle();
      final filter = tester.widget<SegmentedButton<dynamic>>(
        find.bySubtype<SegmentedButton<dynamic>>(),
      );
      final background = filter.style!.backgroundColor!;
      expect(
        background.resolve({WidgetState.selected}),
        const Color(0xffffdc18),
      );
      expect(background.resolve({}), const Color(0xfffff9f0));
      for (final label in ['Assignments', 'Availability', 'Study Plan']) {
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.byType(Marker),
          ),
          findsOneWidget,
        );
        final marker = find.descendant(of: nav, matching: find.byType(Marker));
        expect(
          tester.getCenter(marker).dx,
          closeTo(
            tester
                .getCenter(find.descendant(of: nav, matching: find.text(label)))
                .dx,
            1,
          ),
        );
        expect(tester.takeException(), isNull);
      }
    },
  );
}
