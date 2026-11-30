import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:komnotmorng2/core/task_colors.dart';
import 'package:komnotmorng2/viewmodels/schedules/select_sche_vm.dart';
import 'package:komnotmorng2/views/weekly_progress_screen.dart';

import 'schedule_fixture.dart';

void main() {
  group('weeklyStats', () {
    final now = DateTime(2026, 1, 3, 12);

    test('returns seven calendar days across the year boundary', () {
      final days = weeklyStats([], now);

      expect(days.map((day) => day.day), [
        DateTime(2025, 12, 28),
        DateTime(2025, 12, 29),
        DateTime(2025, 12, 30),
        DateTime(2025, 12, 31),
        DateTime(2026, 1, 1),
        DateTime(2026, 1, 2),
        DateTime(2026, 1, 3),
      ]);
      expect(days.every((d) => d.total == 0), isTrue);
    });

    test(
      'buckets by end date and excludes cancelled and out of range tasks',
      () {
        final days = weeklyStats([
          schedule(1, 'Just outside', DateTime.utc(2025, 12, 27, 23, 59)),
          schedule(2, 'First day', DateTime.utc(2025, 12, 28)),
          schedule(
            3,
            'Overnight',
            DateTime.utc(2026, 1, 3, 0, 15),
            start: DateTime.utc(2026, 1, 2, 23),
            status: 'completed',
          ),
          schedule(
            4,
            'Cancelled',
            DateTime.utc(2026, 1, 3, 11),
            status: 'cancelled',
          ),
          schedule(5, 'Tomorrow', DateTime.utc(2026, 1, 4)),
        ], now);

        expect(days.map((day) => day.total), [1, 0, 0, 0, 0, 0, 1]);
        expect(days.first.missed, 1);
        expect(days.last.completed, 1);
        expect(days.last.missed, 0);
      },
    );

    test('keeps a task ending now or later in the remaining count', () {
      final day = weeklyStats([
        schedule(1, 'Expired', DateTime.utc(2026, 1, 3, 11, 59)),
        schedule(2, 'At cutoff', DateTime.utc(2026, 1, 3, 12)),
        schedule(3, 'Upcoming', DateTime.utc(2026, 1, 3, 13)),
        schedule(
          4,
          'Finished early',
          DateTime.utc(2026, 1, 3, 14),
          status: 'completed',
        ),
      ], now).last;

      expect(day.total, 4);
      expect(day.completed, 1);
      expect(day.missed, 1);
      expect(day.remaining, 2);
    });
  });

  group('currentStreak', () {
    final cases = [
      (name: 'no completions', counts: [0, 0, 0], streak: 0),
      (name: 'only today', counts: [0, 3], streak: 1),
      (name: 'quiet today', counts: [0, 1, 2, 0], streak: 2),
      (name: 'a gap before today', counts: [2, 2, 0, 1], streak: 1),
      (name: 'a gap before quiet today', counts: [1, 0, 0], streak: 0),
      (name: 'the entire week', counts: [1, 1, 1, 1, 1, 1, 1], streak: 7),
    ];

    for (final entry in cases) {
      test(entry.name, () {
        final days = [
          for (final (index, count) in entry.counts.indexed)
            DayStat(
              day: DateTime(2026, 1, index + 1),
              completed: count,
              missed: 0,
              total: count,
            ),
        ];
        expect(currentStreak(days), entry.streak);
      });
    }
  });

  testWidgets('updates empty state, chart semantics and highlights together', (
    tester,
  ) async {
    addTearDown(Get.reset);
    await tester.binding.setSurfaceSize(const Size(800, 950));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final vm = Get.put<SelectScheduleVM>(StubScheduleList());
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: const [TaskColors.light]),
        home: const WeeklyProgressScreen(),
      ),
    );

    expect(find.text('0 of 0 tasks completed'), findsOneWidget);
    expect(find.text('No tasks this week yet'), findsOneWidget);
    expect(find.text('Best day: none yet'), findsOneWidget);

    final now = DateTime.now();
    final earlier = DateTime(now.year, now.month, now.day - 2, 12);
    final yesterday = DateTime(now.year, now.month, now.day - 1, 12);
    vm.schedules.assignAll([
      schedule(1, 'Earlier completion', earlier, status: 'completed'),
      schedule(2, 'Later completion', yesterday, status: 'completed'),
      schedule(3, 'Missed yesterday', yesterday),
    ]);
    await tester.pumpAndSettle();

    expect(find.text('No tasks this week yet'), findsNothing);
    expect(find.text('67%'), findsOneWidget);
    expect(find.text('2 of 3 tasks completed'), findsOneWidget);
    expect(
      find.text('Best day: ${DateFormat('EEEE').format(earlier)} · 1 done'),
      findsOneWidget,
    );
    expect(find.text('Missed this week: 1'), findsOneWidget);
    expect(find.text('Current streak: 2 days'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        RegExp(
          '${DateFormat('E').format(yesterday)}: 1 completed, 1 missed, 0 remaining',
        ),
      ),
      findsOneWidget,
    );
  });
}
