import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/repositories/auth_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final AuthRepository repository = AuthRepository.instance;

  test('auth falls back to FirebaseAuth.instance when no auth is set', () {
    expect(
      () => repository.auth,
      throwsA(isA<FirebaseException>()),
    );
  });

  group('AuthRepository', () {
    late MockFirebaseAuth mockAuth;

    setUp(() {
      mockAuth = MockFirebaseAuth();
      repository.setAuth(mockAuth);
    });

    test('getCurrentUser returns null when signed out', () {
      expect(repository.getCurrentUser(), isNull);
    });

    test('signUpWithEmail returns the newly created user', () async {
      final User? user =
          await repository.signUpWithEmail('new@example.com', 'password123');

      expect(user, isNotNull);
      expect(user?.email, 'new@example.com');
      expect(repository.getCurrentUser(), same(user));
    });

    test('signInWithEmail returns the signed-in user', () async {
      final MockUser expectedUser = MockUser(
        uid: 'user-id',
        email: 'user@example.com',
      );
      mockAuth.mockUser = expectedUser;

      final User? user =
          await repository.signInWithEmail('user@example.com', 'password123');

      expect(user, same(expectedUser));
      expect(repository.getCurrentUser(), same(expectedUser));
    });

    test('signOut clears the current user', () async {
      final MockUser expectedUser = MockUser(email: 'user@example.com');
      mockAuth.mockUser = expectedUser;
      await mockAuth.signInWithEmailAndPassword(
        email: 'user@example.com',
        password: 'password123',
      );

      await repository.signOut();

      expect(repository.getCurrentUser(), isNull);
    });

    test('watchAuthState emits sign-in and sign-out updates', () async {
      final MockUser expectedUser = MockUser(
        uid: 'user-id',
        email: 'user@example.com',
      );
      mockAuth.mockUser = expectedUser;

      final Future<void> authUpdates = expectLater(
        repository.watchAuthState(),
        emitsInOrder([null, expectedUser, null]),
      );

      await repository.signInWithEmail('user@example.com', 'password123');
      await repository.signOut();
      await authUpdates;
    });

    group('getErrorMessage', () {
      final Map<String, String> messagesByCode = {
        'invalid-email': 'Please enter a valid email address.',
        'user-not-found': 'No user found with that email address.',
        'wrong-password': 'Incorrect email or password.',
        'invalid-credential': 'Incorrect email or password.',
        'email-already-in-use':
            'An account with that email address already exists.',
        'weak-password': 'Password must be at least 6 characters long.',
      };

      for (final MapEntry<String, String> entry in messagesByCode.entries) {
        test('maps ${entry.key}', () {
          expect(
            repository.getErrorMessage(FirebaseAuthException(code: entry.key)),
            entry.value,
          );
        });
      }

      test('returns a generic message for an unmapped code', () {
        expect(
          repository.getErrorMessage(
            FirebaseAuthException(code: 'unknown-error'),
          ),
          'Authentication failed. Please try again.',
        );
      });
    });
  });
}
