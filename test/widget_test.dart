import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:komnotmorng2/core/auth_guard.dart';
import 'package:komnotmorng2/core/task_colors.dart';
import 'package:komnotmorng2/data/local_storage.dart';
import 'package:komnotmorng2/features/splash/splash_screen.dart';
import 'package:komnotmorng2/main.dart' as app;
import 'package:komnotmorng2/viewmodels/login_vm.dart';
import 'package:komnotmorng2/viewmodels/schedules/select_sche_vm.dart';
import 'package:komnotmorng2/views/home_screen.dart';
import 'package:komnotmorng2/views/login_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'schedule_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });
  tearDown(() => Get.reset());

  test(
    'guard rejects missing or zero user IDs, even with a saved email',
    () async {
      final guard = AuthGuard();
      await LocalStorage.init();
      expect(guard.redirect('/HomeScreen')?.name, '/LoginScreen');

      await LocalStorage.saveId(0);
      await LocalStorage.saveEmail('old@example.test');
      expect(guard.redirect('/ScheduleScreen')?.name, '/LoginScreen');

      await LocalStorage.saveId(42);
      expect(guard.redirect('/ScheduleScreen'), isNull);

      await LocalStorage.removeEverything();
      expect(guard.redirect('/HomeScreen')?.name, '/LoginScreen');
    },
  );

  for (final signedIn in [false, true]) {
    testWidgets(
      'splash routes using the saved user ID (signed in: $signedIn)',
      (tester) async {
        // The email deliberately disagrees with the session state.
        SharedPreferences.setMockInitialValues(
          signedIn ? {'user_id': 42} : {'useremail': 'old@example.test'},
        );
        await LocalStorage.init();
        await tester.pumpWidget(
          GetMaterialApp(
            home: const SplashScreen(),
            getPages: [
              GetPage(
                name: '/HomeScreen',
                page: () => const Scaffold(body: Text('Home destination')),
              ),
              GetPage(
                name: '/LoginScreen',
                page: () => const Scaffold(body: Text('Login destination')),
              ),
            ],
          ),
        );

        final destination = find.text(
          signedIn ? 'Home destination' : 'Login destination',
        );
        await tester.pump(const Duration(milliseconds: 1999));
        expect(destination, findsNothing);
        expect(find.byType(SplashScreen), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 1));
        await tester.pumpAndSettle();
        expect(destination, findsOneWidget);
        expect(Get.key.currentState!.canPop(), isFalse);
      },
    );
  }

  testWidgets(
    'startup restores dark theme and opens Home for a saved session',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'user_id': 42,
        'themeMode': 'dark',
      });
      Get.put<SelectScheduleVM>(StubScheduleList(), permanent: true);
      // Give runApp’s warm-up frame the current widget test clock.
      await tester.pumpWidget(const SizedBox.shrink());
      await app.main();
      await tester.pump();

      final splash = find.byType(SplashScreen);
      expect(splash, findsOneWidget);
      final theme = Theme.of(tester.element(splash));
      expect(theme.brightness, Brightness.dark);
      expect(theme.extension<TaskColors>(), TaskColors.dark);

      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(Get.key.currentState!.canPop(), isFalse);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('sign in and logout both clear previous routes', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 950));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await LocalStorage.init();
    final vm = Get.put(LoginViewModel(), permanent: true);
    vm.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          handler.resolve(
            Response(
              requestOptions: request,
              statusCode: 200,
              data: {
                'message': 'Welcome',
                'data': ['Test User', 42],
              },
            ),
          );
        },
      ),
    );

    await tester.pumpWidget(
      GetMaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Get.toNamed('/LoginScreen'),
              child: const Text('Open sign in'),
            ),
          ),
        ),
        getPages: [
          GetPage(name: '/LoginScreen', page: () => const LoginScreen()),
          GetPage(
            name: '/HomeScreen',
            middlewares: [AuthGuard()],
            page: () => Scaffold(
              body: TextButton(
                onPressed: vm.logout,
                child: const Text('Log out'),
              ),
            ),
          ),
        ],
      ),
    );

    await tester.tap(find.text('Open sign in'));
    await tester.pumpAndSettle();
    final inputs = find.byType(TextFormField);
    await tester.enterText(inputs.at(0), 'user@example.test');
    await tester.enterText(inputs.at(1), 'password123');
    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('Log out'), findsOneWidget);
    expect(LocalStorage.isLoggedIn, isTrue);
    expect(Get.key.currentState!.canPop(), isFalse);

    // Let the success snackbar's timer and dismissal animation finish.
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(LocalStorage.isLoggedIn, isFalse);
    expect(Get.key.currentState!.canPop(), isFalse);
  });
}
