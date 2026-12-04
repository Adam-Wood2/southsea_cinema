import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/main.dart';
import 'package:southsea_cinema/repositories/auth_repository.dart';
import 'package:southsea_cinema/repositories/movie_repository.dart';
import 'package:southsea_cinema/repositories/settings_repository.dart';
import 'package:southsea_cinema/views/settings_view.dart';

const String testUserId = "settings-test-user";

void main() {
  late FakeFirebaseFirestore settingsFirestore;

  setUp(() {
    AuthRepository.instance.setAuth(MockFirebaseAuth());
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

  void signIn() {
    AuthRepository.instance.setAuth(
      MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: testUserId, email: "test@email.com"),
      ),
    );
  }

  Future<void> seedSettings(Map<String, dynamic> data) {
    return settingsFirestore
        .collection("users")
        .doc(testUserId)
        .set(data);
  }

  group("SettingsView tests", () {
    testWidgets("SettingsView displays form fields and switches",
        (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: SettingsView()));
      await tester.pumpAndSettle();

      expect(find.text("Customer Profile"), findsOneWidget);
      expect(find.byType(TextField), findsNWidgets(3));
      expect(find.byKey(const Key("theme-mode-switch")), findsOneWidget);
      expect(find.text("SAVE SETTINGS"), findsOneWidget);
    });

    testWidgets(
        "Filling in fields and toggling switch, then saving, updates state",
        (WidgetTester tester) async {
      signIn();
      await tester.pumpWidget(const MaterialApp(home: SettingsView()));

      final Finder addressField =
          find.widgetWithText(TextField, "Enter your current home address");
      final Finder emailField =
          find.widgetWithText(TextField, "Enter your email address");
      final Finder patronNumberField =
          find.widgetWithText(TextField, "Enter your patron number");
      final Finder switchFinder = find.byKey(const Key("newsletter-switch"));

      await tester.enterText(addressField, "test address");
      await tester.enterText(emailField, "test email");
      await tester.enterText(patronNumberField, "1234");

      expect(tester.widget<Switch>(switchFinder).value, isFalse);
      await tester.tap(switchFinder);
      await tester.pump();
      expect(tester.widget<Switch>(switchFinder).value, isTrue);

      await tester.tap(find.text("SAVE SETTINGS"));
      await tester.pumpAndSettle();
      expect(find.text("Settings saved"), findsOneWidget);

      final Map<String, dynamic>? savedSettings =
          (await settingsFirestore.collection("users").doc(testUserId).get())
              .data();
      expect(savedSettings?["address"], "test address");
      expect(savedSettings?["email"], "test email");
      expect(savedSettings?["patronNumber"], "1234");
      expect(savedSettings?["receiveNewsletter"], isTrue);

      //recreate screen to ensure inputs stay
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(const MaterialApp(home: SettingsView()));
      await tester.pumpAndSettle();

      expect(find.text("test address"), findsOneWidget);
      expect(find.text("test email"), findsOneWidget);
      expect(find.text("1234"), findsOneWidget);
      final Switch reopenedSwitch =
          tester.widget<Switch>(find.byKey(const Key("newsletter-switch")));
      expect(reopenedSwitch.value, isTrue);
    });

    testWidgets("SettingsView pre-fills saved settings on opening",
        (WidgetTester tester) async {
      signIn();
      await seedSettings(<String, dynamic>{
        "address": "test address",
        "email": "test@email.com",
        "patronNumber": "1234",
        "receiveNewsletter": true,
      });

      await tester.pumpWidget(const MaterialApp(home: SettingsView()));
      await tester.pumpAndSettle();

      expect(find.text("test address"), findsOneWidget);
      expect(find.text("test@email.com"), findsOneWidget);
      expect(find.text("1234"), findsOneWidget);
      final Switch switchWidget =
          tester.widget<Switch>(find.byKey(const Key("newsletter-switch")));
      expect(switchWidget.value, isTrue);
    });

    testWidgets("theme switch defaults to dark mode",
        (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: SettingsView()));
      await tester.pumpAndSettle();

      expect(
        tester.widget<Switch>(find.byKey(const Key("theme-mode-switch"))).value,
        isTrue,
      );
    });

    testWidgets("theme switch loads the saved light mode",
        (WidgetTester tester) async {
      signIn();
      await seedSettings(<String, dynamic>{"isDarkMode": false});

      await tester.pumpWidget(const MaterialApp(home: SettingsView()));
      await tester.pumpAndSettle();

      expect(
        tester.widget<Switch>(find.byKey(const Key("theme-mode-switch"))).value,
        isFalse,
      );
    });

    testWidgets(
        "saving the theme switch persists and reports the selected mode",
        (WidgetTester tester) async {
      ThemeMode? savedThemeMode;
      signIn();
      await tester.pumpWidget(MaterialApp(
        home: SettingsView(
          onThemeModeSaved: (ThemeMode themeMode) {
            savedThemeMode = themeMode;
          },
        ),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key("theme-mode-switch")));
      await tester.tap(find.text("SAVE SETTINGS"));
      await tester.pumpAndSettle();

      expect(savedThemeMode, ThemeMode.light);
      final Map<String, dynamic>? savedSettings =
          (await settingsFirestore.collection("users").doc(testUserId).get())
              .data();
      expect(savedSettings?["isDarkMode"], isFalse);
    });
  });

  group("Settings persistance tests", () {
    testWidgets("SettingsView text fields are blank by default",
        (WidgetTester tester) async {
      await tester.pumpWidget(const SouthseaCinemaApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip("Open navigation menu"));
      await tester.pumpAndSettle();

      await tester.tap(find.text("My Settings").first);
      await tester.pumpAndSettle();

      expect(find.text("Enter your current home address"), findsOneWidget);
      expect(find.text("Enter your email address"), findsOneWidget);
      expect(find.text("Enter your patron number"), findsOneWidget);
      final Switch switchWidget =
          tester.widget<Switch>(find.byKey(const Key("newsletter-switch")));
      expect(switchWidget.value, isFalse);
    });

    testWidgets(
        "SettingsView loads pre-filled values when navigated to from HomeView",
        (WidgetTester tester) async {
      signIn();
      await seedSettings(<String, dynamic>{
        "address": "test address",
        "email": "test@email.com",
        "patronNumber": "1234",
        "receiveNewsletter": true,
      });

      await tester.pumpWidget(const SouthseaCinemaApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip("Open navigation menu"));
      await tester.pumpAndSettle();

      await tester.tap(find.text("My Settings").first);
      await tester.pumpAndSettle();
      expect(find.text("test address"), findsOneWidget);
      expect(find.text("test@email.com"), findsOneWidget);
      expect(find.text("1234"), findsOneWidget);
      final Switch switchWidget =
          tester.widget<Switch>(find.byKey(const Key("newsletter-switch")));
      expect(switchWidget.value, isTrue);
    });
  });
}
