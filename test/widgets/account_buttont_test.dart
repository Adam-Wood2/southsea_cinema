import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/repositories/auth_repository.dart';
import 'package:southsea_cinema/widgets/account_button.dart';

class RecordingNavigatorObserver extends NavigatorObserver {
  final List<Route<dynamic>> pushedRoutes = [];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushedRoutes.add(route);
    super.didPush(route, previousRoute);
  }
}

void main() {
  late MockFirebaseAuth mockAuth;

  setUp(() {
    mockAuth = MockFirebaseAuth();
    AuthRepository.instance.setAuth(mockAuth);
  });

  group("AccountButton", () {
    testWidgets("shows Log In while signed out", (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: AccountButton()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("Log In"), findsOneWidget);
    });

    testWidgets("opens the auth route when tapped from a named route",
        (WidgetTester tester) async {
      final RecordingNavigatorObserver observer = RecordingNavigatorObserver();
      await tester.pumpWidget(
        MaterialApp(
          navigatorObservers: [observer],
          home: const Scaffold(body: AccountButton()),
          routes: {
            "/auth": (_) => const Scaffold(body: Text("Auth screen")),
          },
        ),
      );
      await tester.pumpAndSettle();
      final int pushesBeforeTap = observer.pushedRoutes.length;

      await tester.tap(find.widgetWithText(ElevatedButton, "Log In"));
      await tester.pumpAndSettle();

      expect(find.text("Auth screen"), findsOneWidget);
      expect(observer.pushedRoutes.length, pushesBeforeTap + 1);
      expect(observer.pushedRoutes.last.settings.name, "/auth");
    });

    testWidgets("opens the auth route from an unnamed route",
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (BuildContext context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      settings: const RouteSettings(),
                      builder: (_) => const Scaffold(body: AccountButton()),
                    ),
                  );
                },
                child: const Text("Open unnamed route"),
              ),
            ),
          ),
          routes: {
            "/auth": (_) => const Scaffold(body: Text("Auth screen")),
          },
        ),
      );
      await tester.tap(find.text("Open unnamed route"));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ElevatedButton, "Log In"));
      await tester.pumpAndSettle();

      expect(find.text("Auth screen"), findsOneWidget);
    });

    testWidgets("opens the auth route when no ModalRoute is available",
        (WidgetTester tester) async {
      final GlobalKey<NavigatorState> navigatorKey =
          GlobalKey<NavigatorState>();
      ModalRoute<dynamic>? buttonRoute;
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigatorKey,
          home: const Scaffold(body: Text("Home screen")),
          routes: {
            "/auth": (_) => const Scaffold(body: Text("Auth screen")),
          },
        ),
      );
      final OverlayEntry entry = OverlayEntry(
        builder: (BuildContext context) => Positioned(
          top: 0,
          left: 0,
          child: Material(
            child: Builder(
              builder: (BuildContext context) {
                buttonRoute = ModalRoute.of(context);
                return const AccountButton();
              },
            ),
          ),
        ),
      );
      navigatorKey.currentState!.overlay!.insert(entry);
      await tester.pumpAndSettle();

      expect(buttonRoute, isNull);
      await tester.tap(find.widgetWithText(ElevatedButton, "Log In"));
      await tester.pumpAndSettle();
      entry.remove();
      await tester.pumpAndSettle();

      expect(find.text("Auth screen"), findsOneWidget);
    });

    testWidgets("does not push another auth route when already on /auth",
        (WidgetTester tester) async {
      final RecordingNavigatorObserver observer = RecordingNavigatorObserver();
      await tester.pumpWidget(
        MaterialApp(
          initialRoute: "/auth",
          navigatorObservers: [observer],
          routes: {
            "/auth": (_) => const Scaffold(body: AccountButton()),
          },
        ),
      );
      await tester.pumpAndSettle();
      final int pushesBeforeTap = observer.pushedRoutes.length;

      await tester.tap(find.widgetWithText(ElevatedButton, "Log In"));
      await tester.pumpAndSettle();

      expect(observer.pushedRoutes.length, pushesBeforeTap);
    });

    testWidgets("shows Sign Out when signed in", (WidgetTester tester) async {
      mockAuth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: "user-id", email: "user@example.com"),
      );
      AuthRepository.instance.setAuth(mockAuth);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: AccountButton()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("Sign Out"), findsOneWidget);
      expect(find.text("Log In"), findsNothing);
    });

    testWidgets("signs out and changes the button back to Log In",
        (WidgetTester tester) async {
      mockAuth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: "user-id", email: "user@example.com"),
      );
      AuthRepository.instance.setAuth(mockAuth);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: AccountButton()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text("Sign Out"), findsOneWidget);

      await tester.tap(find.widgetWithText(ElevatedButton, "Sign Out"));
      await tester.pumpAndSettle();

      expect(mockAuth.currentUser, isNull);
      expect(find.text("Log In"), findsOneWidget);
      expect(find.text("Sign Out"), findsNothing);
    });
  });
}
