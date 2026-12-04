import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/constants.dart';
import 'package:southsea_cinema/main.dart';
import 'package:southsea_cinema/repositories/auth_repository.dart';
import 'package:southsea_cinema/repositories/movie_repository.dart';
import 'package:southsea_cinema/repositories/settings_repository.dart';
import 'package:southsea_cinema/views/home_view.dart';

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
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets("App displays HomeView as home", (WidgetTester tester) async {
    await tester.pumpWidget(const SouthseaCinemaApp());
    expect(find.byType(HomeView), findsOneWidget);
    expect(find.text("Southsea Cinema & Arts Centre"), findsOneWidget);
  });

  testWidgets("SouthseaCinemaApp defaults to dark mode",
      (WidgetTester tester) async {
    await tester.pumpWidget(const SouthseaCinemaApp());
    await tester.pumpAndSettle();

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
  });

  testWidgets("SouthseaCinemaApp loads the saved light mode",
      (WidgetTester tester) async {
    const String userId = "light-mode-user";
    AuthRepository.instance.setAuth(
      MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: userId, email: "patron@example.com"),
      ),
    );
    await settingsFirestore.collection("users").doc(userId).set(
      <String, dynamic>{"isDarkMode": false},
    );

    await tester.pumpWidget(const SouthseaCinemaApp());
    await tester.pumpAndSettle();

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.light,
    );
  });

  testWidgets("signing out restores the dark mode",
      (WidgetTester tester) async {
    const String userId = "light-mode-user";
    AuthRepository.instance.setAuth(
      MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: userId, email: "patron@example.com"),
      ),
    );
    await settingsFirestore.collection("users").doc(userId).set(
      <String, dynamic>{"isDarkMode": false},
    );

    await tester.pumpWidget(const SouthseaCinemaApp());
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.light,
    );

    await AuthRepository.instance.signOut();
    await tester.pumpAndSettle();

    expect(AuthRepository.instance.getCurrentUser(), isNull);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
  });

  testWidgets("light and dark themes define readable text colors",
      (WidgetTester tester) async {
    await tester.pumpWidget(const SouthseaCinemaApp());
    await tester.pumpAndSettle();
    final MaterialApp app = tester.widget<MaterialApp>(
      find.byType(MaterialApp),
    );

    expect(app.darkTheme?.colorScheme.brightness, Brightness.dark);
    expect(app.darkTheme?.scaffoldBackgroundColor, cinemaBackground);
    expect(
        app.darkTheme?.appBarTheme.titleTextStyle?.color, cinemaFontWhite);
    expect(app.theme?.colorScheme.brightness, Brightness.light);
    expect(app.theme?.scaffoldBackgroundColor, cinemaLightBackground);
    expect(app.theme?.appBarTheme.titleTextStyle?.color, cinemaFontBlack);
  });

  test("Android is supported", () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(isSupportPlatform(), isTrue);
  });

  test("Other platforms are not supported", () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(isSupportPlatform(), isFalse);
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    expect(isSupportPlatform(), isFalse);
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    expect(isSupportPlatform(), isFalse);
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    expect(isSupportPlatform(), isFalse);
  });

  testWidgets("The unsupport platform screen explains what to do",
      (WidgetTester tester) async {
    await tester.pumpWidget(const UnsupportedPlatformApp());
    expect(find.textContaining("Android devices"), findsOneWidget);
  });
}
