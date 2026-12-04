import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moneymate/main.dart';
import 'package:moneymate/models/user_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TestUser extends Fake implements User {
  @override
  String get uid => 'test-user';
  @override
  String get email => 'user@example.com';
  @override
  String? displayName = 'Test User';
  @override
  Future<void> updateDisplayName(String? value) async => displayName = value;
}

class TestCredential extends Fake implements UserCredential {
  TestCredential(this.user);
  @override
  final User? user;
}

class TestAuth extends Fake implements FirebaseAuth {
  @override
  User? currentUser;
  String? errorCode;
  final changes = StreamController<User?>.broadcast();
  @override
  Stream<User?> userChanges() => changes.stream;
  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    if (errorCode != null) throw FirebaseAuthException(code: errorCode!);
    currentUser = TestUser();
    changes.add(currentUser);
    return TestCredential(currentUser);
  }

  @override
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) => signInWithEmailAndPassword(email: email, password: password);

  @override
  Future<void> signOut() async {
    currentUser = null;
    changes.add(null);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Firebase owns session; local credentials are not used or written',
    () async {
      SharedPreferences.setMockInitialValues({'user_name': 'Old local user'});
      final prefs = await SharedPreferences.getInstance();
      final auth = TestAuth();
      final model = UserModel(prefs, auth);
      addTearDown(model.close);
      addTearDown(auth.changes.close);
      expect(model.isSignedIn, isFalse);
      await model.register(
        'Cloud user',
        email: 'user@example.com',
        password: 'long-password',
        age: 23,
      );
      expect(model.name, 'Cloud user');
      expect(prefs.getString('user_profile'), isNull);
      final restored = UserModel(prefs, auth);
      addTearDown(restored.close);
      expect(restored.isSignedIn, isTrue);
      expect(restored.age, 23);
      await model.signOut();
      expect(model.isSignedIn, isFalse);
      auth.errorCode = 'invalid-credential';
      expect(await model.signIn('unknown@example.com', 'wrong'), isFalse);
      auth.errorCode = 'network-request-failed';
      await expectLater(
        model.signIn('user@example.com', 'password'),
        throwsA(isA<FirebaseAuthException>()),
      );
      auth.errorCode = null;
      expect(await model.signIn('user@example.com', 'long-password'), isTrue);
    },
  );

  testWidgets(
    'Cloud login shows credential error and network error, allows signup',
    (tester) async {
      final auth = TestAuth()..errorCode = 'invalid-credential';
      addTearDown(auth.changes.close);
      await tester.pumpWidget(MoneyMateApp(auth: auth));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('profile-email')),
        'unknown@example.com',
      );
      await tester.enterText(
        find.byKey(const ValueKey('profile-password')),
        'incorrect',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      expect(find.text('Incorrect email or password'), findsOneWidget);
      auth.errorCode = 'network-request-failed';
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      expect(find.text('Check your internet connection'), findsOneWidget);
      await tester.tap(find.text('Create a profile'));
      await tester.pumpAndSettle();
      expect(find.text('Create your account'), findsOneWidget);
      expect(find.byKey(const ValueKey('profile-name')), findsOneWidget);
    },
  );
}
