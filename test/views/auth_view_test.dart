import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/repositories/auth_repository.dart';
import 'package:southsea_cinema/views/auth_view.dart';

class ThrowingFirebaseAuth extends MockFirebaseAuth {
  ThrowingFirebaseAuth(this.exception);

  final Exception exception;

  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    throw exception;
  }
}

void main() {
  setUp(() {
    AuthRepository.instance.setAuth(MockFirebaseAuth());
  });

  Future<void> openAuthView(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (BuildContext context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (BuildContext context) => const AuthView(),
                    ),
                  );
                },
                child: const Text("Open authentication"),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text("Open authentication"));
    await tester.pumpAndSettle();
  }

  Future<void> enterCredentials(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField).first, "user@example.com");
    await tester.enterText(find.byType(TextField).last, "password123");
  }

  group("AuthView", () {
    testWidgets("validates when either required field is empty",
        (WidgetTester tester) async {
      await openAuthView(tester);

      await tester.tap(find.widgetWithText(ElevatedButton, "Sign In"));
      await tester.pump();
      expect(
        find.text("Please enter both an email and a password"),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextField).first, "user@example.com");
      await tester.tap(find.widgetWithText(ElevatedButton, "Sign In"));
      await tester.pump();
      expect(
        find.text("Please enter both an email and a password"),
        findsOneWidget,
      );
    });

    testWidgets("toggles between sign-in and registration modes",
        (WidgetTester tester) async {
      await openAuthView(tester);

      expect(find.text("Sign In"), findsNWidgets(2));
      expect(find.text("Need an account? Register"), findsOneWidget);

      await tester.tap(find.text("Need an account? Register"));
      await tester.pump();

      expect(find.text("Create Account"), findsOneWidget);
      expect(find.text("Register"), findsOneWidget);
      expect(find.text("Already have an account? Sign In"), findsOneWidget);

      await tester.tap(find.text("Already have an account? Sign In"));
      await tester.pump();

      expect(find.text("Sign In"), findsNWidgets(2));
    });

    testWidgets("registers and returns to the previous screen",
        (WidgetTester tester) async {
      await openAuthView(tester);
      await tester.tap(find.text("Need an account? Register"));
      await tester.pump();
      await enterCredentials(tester);

      await tester.tap(find.text("Register"));
      await tester.pumpAndSettle();

      expect(find.text("Open authentication"), findsOneWidget);
      expect(find.text("Create Account"), findsNothing);
    });

    testWidgets("signs in and returns to the previous screen",
        (WidgetTester tester) async {
      await openAuthView(tester);
      await enterCredentials(tester);

      await tester.tap(find.widgetWithText(ElevatedButton, "Sign In"));
      await tester.pumpAndSettle();

      expect(find.text("Open authentication"), findsOneWidget);
      expect(find.text("Sign In"), findsNothing);
    });

    testWidgets("shows the mapped Firebase authentication error",
        (WidgetTester tester) async {
      AuthRepository.instance.setAuth(
        ThrowingFirebaseAuth(
          FirebaseAuthException(code: "wrong-password"),
        ),
      );
      await openAuthView(tester);
      await enterCredentials(tester);

      await tester.tap(find.widgetWithText(ElevatedButton, "Sign In"));
      await tester.pumpAndSettle();

      expect(find.text("Incorrect email or password."), findsOneWidget);
      expect(find.text("Sign In"), findsNWidgets(2));
    });

    testWidgets("shows a fallback message for a general exception",
        (WidgetTester tester) async {
      AuthRepository.instance.setAuth(
        ThrowingFirebaseAuth(Exception("Unexpected failure")),
      );
      await openAuthView(tester);
      await enterCredentials(tester);

      await tester.tap(find.widgetWithText(ElevatedButton, "Sign In"));
      await tester.pumpAndSettle();

      expect(
        find.text(
          "Could not complete sign-in: Exception: Unexpected failure",
        ),
        findsOneWidget,
      );
      expect(find.text("Sign In"), findsNWidgets(2));
    });
  });
}
