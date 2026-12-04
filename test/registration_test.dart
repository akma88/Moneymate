import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:moneymate/main.dart';
import 'package:moneymate/home_screen.dart';
import 'package:moneymate/registration_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:moneymate/models/user_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Sign in before registration shows an error and offers signup', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(MoneyMateApp(preferences: prefs));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('profile-name')), findsNothing);
    await tester.enterText(
      find.byKey(const ValueKey('profile-email')),
      'unknown@example.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('profile-password')),
      'some-password',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(
      find.text('No account on this device. Create a profile first.'),
      findsOneWidget,
    );
    expect(UserModel(prefs).isSignedIn, isFalse);
    expect(prefs.getString('user_profile'), isNull);
    await tester.tap(find.text('Create a profile'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('profile-name')), findsOneWidget);
    expect(
      find.text('No account on this device. Create a profile first.'),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Registration validates age and confirmation on a narrow screen',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const MoneyMateApp());
      final context = tester.element(find.byType(HomeScreen));
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const RegistrationScreen()),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('profile-name')),
        'Aruzhan',
      );
      await tester.enterText(
        find.byKey(const ValueKey('profile-email')),
        'a@example.com',
      );
      await tester.enterText(find.byKey(const ValueKey('profile-age')), '0');
      await tester.enterText(
        find.byKey(const ValueKey('profile-password')),
        'valid-password',
      );
      await tester.enterText(
        find.byKey(const ValueKey('profile-password-confirm')),
        'different',
      );
      await tester.ensureVisible(find.text('Save profile'));
      await tester.tap(find.text('Save profile'));
      await tester.pumpAndSettle();
      expect(find.text('Enter an age from 1 to 120'), findsOneWidget);
      expect(find.text('Passwords do not match'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'Password and age persist; incorrect credentials cannot sign in',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final user = UserModel(prefs);
      await user.register(
        'Aruzhan',
        email: 'a@example.com',
        age: 21,
        password: 'private-password',
      );
      expect(
        prefs.getString('user_profile'),
        isNot(contains('private-password')),
      );
      expect(UserModel(prefs).age, 21);
      await user.signOut();
      final restored = UserModel(prefs);
      expect(
        await restored.signIn('unknown@example.com', 'private-password'),
        isFalse,
      );
      expect(await restored.signIn('a@example.com', 'incorrect'), isFalse);
      expect(restored.isSignedIn, isFalse);
      await expectLater(
        restored.register('Other', password: 'replacement'),
        throwsStateError,
      );
      expect(
        await restored.signIn('a@example.com', 'private-password'),
        isTrue,
      );
      await restored.register('Updated', age: 22);
      await restored.signOut();
      expect(
        await restored.signIn('a@example.com', 'private-password'),
        isTrue,
      );
      expect(restored.age, 22);
      await restored.register('Updated', password: 'new-password');
      await restored.signOut();
      expect(
        await restored.signIn('a@example.com', 'private-password'),
        isFalse,
      );
      expect(await restored.signIn('a@example.com', 'new-password'), isTrue);
    },
  );

  test(
    'Legacy profile can add credentials and invalid input is rejected',
    () async {
      SharedPreferences.setMockInitialValues({'user_name': 'Legacy'});
      final prefs = await SharedPreferences.getInstance();
      final user = UserModel(prefs);
      expect(user.hasPassword, isFalse);
      await expectLater(user.register('Legacy', age: 121), throwsArgumentError);
      await expectLater(
        user.register('Legacy', password: 'short'),
        throwsArgumentError,
      );
      await user.register(
        'Legacy',
        email: 'old@example.com',
        age: 30,
        password: 'valid-password',
      );
      expect(UserModel(prefs).hasPassword, isTrue);
    },
  );
}
