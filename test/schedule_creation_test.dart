import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:intl/intl.dart';
import 'package:komnotmorng2/models/categories/select_cate_model.dart';
import 'package:komnotmorng2/viewmodels/categories/select_cate_vm.dart';
import 'package:komnotmorng2/viewmodels/schedules/create_sche_vm.dart';
import 'package:komnotmorng2/viewmodels/schedules/select_sche_vm.dart';
import 'package:komnotmorng2/views/schedule_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'schedule_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => Get.reset());

  for (final (payload, expected) in <(Map<String, String>, String)>[
    (
      {'message': 'That time slot is unavailable'},
      'That time slot is unavailable',
    ),
    ({}, 'Bad request: Missing required fields'),
  ]) {
    test(
      'a returned HTTP 400 reports "$expected" without refreshing',
      () async {
        SharedPreferences.setMockInitialValues({'user_id': 42});
        final list = Get.put<SelectScheduleVM>(StubScheduleList());
        final vm = ScheduleVm();
        // Resolve rather than reject to exercise handling of a returned 400.
        vm.dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (request, handler) {
              handler.resolve(
                Response(
                  requestOptions: request,
                  statusCode: 400,
                  data: payload,
                ),
              );
            },
          ),
        );

        final created = await vm.createTask(
          category_id: 1,
          title: 'Study',
          date: '2026-01-03',
          start: '09:00:00',
          end: '10:30:00',
        );

        expect(created, isFalse);
        expect(vm.statusCode.value, '400');
        expect(vm.errorMessage.value, expected);
        expect(vm.successMessage.value, isEmpty);
        expect(vm.isLoading.value, isFalse);
        expect((list as StubScheduleList).fetchCount, 0);
      },
    );
  }

  for (final serverMessage in ['That time slot is unavailable', '']) {
    testWidgets(
      'keeps the form for retry when creation fails: "$serverMessage"',
      (tester) async {
        final vm = await pumpForm(tester);
        await fillForm(tester);
        await tester.tap(find.text('CREATE TASK'));
        await tester.pump();
        vm.result.complete((false, serverMessage));
        await tester.pumpAndSettle();

        expect(
          find.text(
            serverMessage.isEmpty ? 'Could not create the task' : serverMessage,
          ),
          findsOneWidget,
        );
        expect(find.text('Read chapter'), findsOneWidget);
        expect(find.text('Study'), findsOneWidget);
        expect(find.text('High'), findsOneWidget);
        expect(
          tester.widgetList<Switch>(find.byType(Switch)).map((s) => s.value),
          [true, true],
        );
        expect(
          tester
              .widgetList<EditableText>(find.byType(EditableText))
              .skip(1)
              .every((field) => field.controller.text.isNotEmpty),
          isTrue,
        );
        await finishSnackbar(tester);
      },
    );
  }

  testWidgets('clears the form only after the server confirms creation', (
    tester,
  ) async {
    final vm = await pumpForm(tester);
    final today = DateTime.now();
    final nextMonth = DateTime(today.year, today.month + 1);
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    expect(find.text(DateFormat('MMMM y').format(nextMonth)), findsOneWidget);
    await fillForm(tester);
    await tester.tap(find.text('CREATE TASK'));
    await tester.pump();

    expect(vm.submitted, (
      'Read chapter',
      1,
      DateFormat('yyyy-MM-dd').format(nextMonth),
      '09:00:00',
      '10:30:00',
      'high',
    ));
    expect(find.text('Read chapter'), findsOneWidget);

    vm.result.complete((true, 'Task created'));
    await tester.pumpAndSettle();

    expect(find.text('Task created'), findsOneWidget);
    expect(find.text(DateFormat('MMMM y').format(today)), findsOneWidget);
    expect(find.text('Read chapter'), findsNothing);
    expect(find.text('Select category'), findsOneWidget);
    expect(find.text('Select priority'), findsOneWidget);
    expect(find.text('00:00'), findsNWidgets(2));
    expect(
      tester
          .widgetList<EditableText>(find.byType(EditableText))
          .every((field) => field.controller.text.isEmpty),
      isTrue,
    );
    expect(tester.widgetList<Switch>(find.byType(Switch)).map((s) => s.value), [
      false,
      false,
    ]);
    await finishSnackbar(tester);
  });

  testWidgets('ignores a successful response after the form is disposed', (
    tester,
  ) async {
    final vm = await pumpForm(tester);
    await fillForm(tester);
    await tester.tap(find.text('CREATE TASK'));
    await tester.pump();
    expect(vm.submitted, isNotNull);

    await tester.pumpWidget(const SizedBox.shrink());
    vm.result.complete((true, 'Task created'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}

Future<void> finishSnackbar(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 4));
  await tester.pumpAndSettle();
}

Future<PendingScheduleVm> pumpForm(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(800, 1100));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  Get.put(SelectCateVM()).categories.add(CategoryModel(id: 1, name: 'Study'));
  final vm = PendingScheduleVm();
  Get.put<ScheduleVm>(vm);
  await tester.pumpWidget(
    GetMaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
      home: const ScheduleScreen(),
    ),
  );
  return vm;
}

Future<void> fillForm(WidgetTester tester) async {
  final fields = find.byType(TextFormField);
  await tester.enterText(fields.first, 'Read chapter');
  await tester.tap(find.byType(DropdownButton<int>));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Study').last);
  await tester.pumpAndSettle();

  for (final (index, hour, minute) in [(1, '09', '00'), (2, '10', '30')]) {
    await tester.tap(fields.at(index));
    await tester.pumpAndSettle();
    final inputs = find.descendant(
      of: find.byType(TimePickerDialog),
      matching: find.byType(EditableText),
    );
    await tester.enterText(inputs.at(0), hour);
    await tester.enterText(inputs.at(1), minute);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
  }

  await tester.tap(find.byType(DropdownButton<String>));
  await tester.pumpAndSettle();
  await tester.tap(find.text('High').last);
  await tester.pumpAndSettle();
  await tester.tap(find.byType(Switch).at(0));
  await tester.tap(find.byType(Switch).at(1));
  await tester.pumpAndSettle();
}

class PendingScheduleVm extends ScheduleVm {
  final result = Completer<(bool, String)>();
  (String, int?, String, String, String, String?)? submitted;

  @override
  Future<bool> createTask({
    // ignore: non_constant_identifier_names
    required int? category_id,
    required String title,
    required String date,
    required String start,
    required String end,
    String? priority,
    bool notification = false,
  }) async {
    submitted = (title, category_id, date, start, end, priority);
    final (created, message) = await result.future;
    if (created) {
      successMessage.value = message;
    } else {
      errorMessage.value = message;
    }
    return created;
  }
}
