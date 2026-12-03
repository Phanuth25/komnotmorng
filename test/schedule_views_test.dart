import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:komnotmorng2/core/task_colors.dart';
import 'package:komnotmorng2/viewmodels/schedules/delete_sche_vm.dart';
import 'package:komnotmorng2/viewmodels/schedules/select_sche_vm.dart';
import 'package:komnotmorng2/viewmodels/schedules/update_sche_vm.dart';
import 'package:komnotmorng2/views/history_screen.dart';
import 'package:komnotmorng2/views/home_screen.dart';
import 'package:komnotmorng2/views/weekly_progress_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'schedule_fixture.dart';

void main() {
  tearDown(() => Get.reset());

  testWidgets('history shows expired and completed tasks newest first', (
    tester,
  ) async {
    await useTallViewport(tester);
    final now = DateTime.now();
    final upcoming = now.add(const Duration(days: 2));
    final expired = now.subtract(const Duration(seconds: 1));
    final older = now.subtract(const Duration(days: 2));
    Get.put<SelectScheduleVM>(
      StubScheduleList([
        schedule(1, 'Expired recently', expired.toUtc()),
        schedule(2, 'Cancelled', older, status: 'cancelled'),
        schedule(3, 'Upcoming', upcoming),
        schedule(4, 'Finished ahead of time', upcoming, status: 'completed'),
        schedule(5, 'Older task', older),
      ]),
    );
    Get.put(DeleteScheduleVM());

    await tester.pumpWidget(themedApp(const HistoryScreen()));

    final completed = find.text('Finished ahead of time');
    final missed = find.text('Expired recently');
    final old = find.text('Older task');
    expect(completed, findsOneWidget);
    expect(missed, findsOneWidget);
    expect(old, findsOneWidget);
    expect(
      tester.getTopLeft(completed).dy,
      lessThan(tester.getTopLeft(missed).dy),
    );
    expect(tester.getTopLeft(missed).dy, lessThan(tester.getTopLeft(old).dy));
    expect(find.text('Cancelled'), findsNothing);
    expect(find.text('Upcoming'), findsNothing);
  });

  testWidgets(
    'history puts UTC timestamps from the same local day under one heading',
    (tester) async {
      await useTallViewport(tester);
      final day = DateTime(2025, 5, 12);
      final early = DateTime(2025, 5, 12, 0, 5).toUtc();
      final late = DateTime(2025, 5, 12, 23, 55).toUtc();
      Get.put<SelectScheduleVM>(
        StubScheduleList([
          schedule(1, 'Early task', early),
          schedule(2, 'Late task', late),
        ]),
      );
      Get.put(DeleteScheduleVM());

      await tester.pumpWidget(themedApp(const HistoryScreen()));

      final format = day.year == DateTime.now().year
          ? 'EEEE, d MMMM'
          : 'd MMMM yyyy';
      final label = find.text(DateFormat(format).format(day));
      final lateTask = find.text('Late task');
      final earlyTask = find.text('Early task');
      expect(label, findsOneWidget);
      expect(
        tester.getTopLeft(label).dy,
        lessThan(tester.getTopLeft(lateTask).dy),
      );
      expect(
        tester.getTopLeft(lateTask).dy,
        lessThan(tester.getTopLeft(earlyTask).dy),
      );
    },
  );

  testWidgets('Home includes both ends of today and opens weekly statistics', (
    tester,
  ) async {
    await useTallViewport(tester);
    SharedPreferences.setMockInitialValues({});
    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    final yesterday = DateTime.utc(now.year, now.month, now.day - 1, 23);
    final tomorrow = DateTime.utc(now.year, now.month, now.day + 1);
    Get.put<SelectScheduleVM>(
      StubScheduleList([
        schedule(1, 'Ends today', today, start: yesterday, status: 'completed'),
        schedule(
          2,
          'Starts today',
          tomorrow,
          start: today,
          status: 'completed',
        ),
        schedule(3, 'Yesterday only', yesterday, status: 'completed'),
        schedule(4, 'Tomorrow only', tomorrow.add(const Duration(hours: 1))),
      ]),
    );
    Get.put(UpdateScheduleVM());
    Get.put(DeleteScheduleVM());

    await tester.pumpWidget(themedApp(const HomeScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Ends today'), findsOneWidget);
    expect(find.text('Starts today'), findsOneWidget);
    expect(find.text('Yesterday only'), findsNothing);
    expect(find.text('Tomorrow only'), findsNothing);
    await tester.tap(find.text('Statistics'));
    await tester.pumpAndSettle();

    expect(find.byType(WeeklyProgressScreen), findsOneWidget);
    expect(find.text('2 of 2 tasks completed'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

GetMaterialApp themedApp(Widget home) => GetMaterialApp(
  theme: ThemeData(extensions: const [TaskColors.light]),
  home: home,
);

Future<void> useTallViewport(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(800, 1000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
}
