import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/main.dart';
import 'package:southsea_cinema/repositories/auth_repository.dart';
import 'package:southsea_cinema/repositories/movie_repository.dart';
import 'package:southsea_cinema/repositories/settings_repository.dart';
import 'package:southsea_cinema/widgets/nav_drawer.dart';

const String testUserEmail = "patron@example.com";
const String testUserId = "drawer-test-user";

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
  late FakeFirebaseFirestore settingsFirestore;

  setUp(() {
    mockAuth = MockFirebaseAuth();
    AuthRepository.instance.setAuth(mockAuth);
    settingsFirestore = FakeFirebaseFirestore();
    SettingsRepository.instance.setFirestore(settingsFirestore);
    MovieRepository.instance
      ..setFirestore(FakeFirebaseFirestore())
      ..clearCache();
    rootBundle.clear();
  });

  tearDown(() {
    MovieRepository.instance
      ..setFirestore(null)
      ..clearCache();
  });

  Widget buildTestApp({List<NavigatorObserver> navigatorObservers = const []}) {
    return MaterialApp(
      navigatorObservers: navigatorObservers,
      home: Scaffold(
        appBar: AppBar(),
        drawer: const NavDrawer(),
        body: const Text("Home screen"),
      ),
      routes: {
        "/auth": (_) => const Scaffold(body: Text("Auth destination")),
        "/basket": (_) => const Scaffold(body: Text("Basket destination")),
        "/settings": (_) => const Scaffold(body: Text("Settings destination")),
      },
    );
  }

  Future<void> openDrawer(WidgetTester tester) async {
    await tester.tap(find.byTooltip("Open navigation menu"));
    await tester.pumpAndSettle();
  }

  group("NavDrawer", () {
    testWidgets("opens the auth screen when signed out",
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();
      await openDrawer(tester);

      expect(find.text("Log In"), findsOneWidget);
      await tester.tap(find.widgetWithText(ElevatedButton, "Log In"));
      await tester.pumpAndSettle();

      expect(find.text("Auth destination"), findsOneWidget);
    });

    testWidgets("closes when the header close button is pressed",
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();
      await openDrawer(tester);

      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      expect(find.text("Home screen"), findsOneWidget);
      expect(find.text("My Basket"), findsNothing);
    });

    testWidgets("navigates to the basket route from its drawer tile",
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();
      await openDrawer(tester);

      await tester.tap(find.text("My Basket"));
      await tester.pumpAndSettle();

      expect(find.text("Basket destination"), findsOneWidget);
    });

    testWidgets("navigates to the settings route from its drawer tile",
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();
      await openDrawer(tester);

      await tester.tap(find.text("My Settings"));
      await tester.pumpAndSettle();

      expect(find.text("Settings destination"), findsOneWidget);
    });

    testWidgets("does not navigate when selecting the current home route",
        (WidgetTester tester) async {
      final RecordingNavigatorObserver observer = RecordingNavigatorObserver();
      await tester.pumpWidget(buildTestApp(navigatorObservers: [observer]));
      await tester.pumpAndSettle();
      await openDrawer(tester);
      final int pushesBeforeTap = observer.pushedRoutes.length;

      await tester.tap(find.text("Home", skipOffstage: false));
      await tester.pumpAndSettle();

      expect(find.text("Home screen"), findsOneWidget);
      expect(observer.pushedRoutes.length, pushesBeforeTap);
    });

    testWidgets("navigates from an unnamed route", (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (BuildContext context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      settings: const RouteSettings(),
                      builder: (_) => Scaffold(
                        appBar: AppBar(),
                        drawer: const NavDrawer(),
                        body: const Text("Unnamed route"),
                      ),
                    ),
                  );
                },
                child: const Text("Open unnamed route"),
              ),
            ),
          ),
          routes: {
            "/auth": (_) => const Scaffold(body: Text("Auth destination")),
            "/basket": (_) => const Scaffold(body: Text("Basket destination")),
            "/settings": (_) =>
                const Scaffold(body: Text("Settings destination")),
          },
        ),
      );
      await tester.tap(find.text("Open unnamed route"));
      await tester.pumpAndSettle();
      await openDrawer(tester);

      await tester.tap(find.text("My Basket"));
      await tester.pumpAndSettle();

      expect(find.text("Basket destination"), findsOneWidget);
    });

    testWidgets("navigates when no ModalRoute is available",
        (WidgetTester tester) async {
      final GlobalKey<NavigatorState> navigatorKey =
          GlobalKey<NavigatorState>();
      ModalRoute<dynamic>? tileRoute;
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigatorKey,
          home: const Scaffold(body: Text("Home screen")),
          routes: {
            "/basket": (_) => const Scaffold(body: Text("Basket destination")),
          },
        ),
      );
      final OverlayEntry entry = OverlayEntry(
        builder: (BuildContext context) => Positioned(
          top: 0,
          left: 0,
          child: SizedBox(
            width: 300,
            child: Material(
              child: Builder(
                builder: (BuildContext context) {
                  tileRoute = ModalRoute.of(context);
                  return const DrawerTile(
                    title: "Open basket",
                    route: "/basket",
                  );
                },
              ),
            ),
          ),
        ),
      );
      navigatorKey.currentState!.overlay!.insert(entry);
      await tester.pumpAndSettle();

      expect(tileRoute, isNull);
      await tester.tap(find.text("Open basket"));
      await tester.pumpAndSettle();
      entry.remove();
      await tester.pumpAndSettle();

      expect(find.text("Basket destination"), findsOneWidget);
    });

    testWidgets("ignores a drawer tile with no destination route",
        (WidgetTester tester) async {
      final RecordingNavigatorObserver observer = RecordingNavigatorObserver();
      await tester.pumpWidget(
        MaterialApp(
          navigatorObservers: [observer],
          home: const Scaffold(
            body: DrawerTile(title: "No destination"),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final int pushesBeforeTap = observer.pushedRoutes.length;

      await tester.tap(find.text("No destination"));
      await tester.pumpAndSettle();

      expect(observer.pushedRoutes.length, pushesBeforeTap);
    });

    testWidgets("displays the signed-in user's email",
        (WidgetTester tester) async {
      mockAuth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: "patron-id", email: testUserEmail),
      );
      AuthRepository.instance.setAuth(mockAuth);

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();
      await openDrawer(tester);

      expect(find.text(testUserEmail), findsOneWidget);
      expect(find.text("Sign Out"), findsOneWidget);
      expect(find.text("Log In"), findsNothing);
    });

    testWidgets("signing out clears the email and returns to Log In",
        (WidgetTester tester) async {
      mockAuth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: "patron-id", email: testUserEmail),
      );
      AuthRepository.instance.setAuth(mockAuth);

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();
      await openDrawer(tester);
      expect(find.text(testUserEmail), findsOneWidget);

      await tester.tap(find.widgetWithText(ElevatedButton, "Sign Out"));
      await tester.pumpAndSettle();

      expect(mockAuth.currentUser, isNull);
      expect(find.text(testUserEmail), findsNothing);
      expect(find.text("Log In"), findsOneWidget);
    });

    testWidgets("saving settings through the drawer updates the root theme",
        (WidgetTester tester) async {
      mockAuth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: testUserId, email: testUserEmail),
      );
      AuthRepository.instance.setAuth(mockAuth);

      await tester.pumpWidget(const SouthseaCinemaApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip("Open navigation menu"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("My Settings").first);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("theme-mode-switch")));
      await tester.tap(find.text("SAVE SETTINGS"));
      await tester.pumpAndSettle();

      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.light,
      );
      final Map<String, dynamic>? savedSettings =
          (await settingsFirestore.collection("users").doc(testUserId).get())
              .data();
      expect(savedSettings?["isDarkMode"], isFalse);
    });
  });
}
