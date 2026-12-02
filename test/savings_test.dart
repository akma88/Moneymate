import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:moneymate/main.dart';
import 'package:moneymate/app_settings.dart';
import 'package:moneymate/app_theme.dart';
import 'package:moneymate/home_screen.dart';
import 'package:moneymate/models/savings_model.dart';
import 'package:moneymate/models/transactions_model.dart';
import 'package:moneymate/savings_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Deadlines persist through contributions; nearest active goal is selected',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final model = SavingsModel(prefs);
      await model.save(
        const SavingsGoal(
          id: 'no-date',
          name: 'Laptop',
          target: 100,
          saved: 90,
        ),
      );
      await model.save(
        SavingsGoal(
          id: 'later',
          name: 'Trip',
          target: 200,
          deadline: DateTime(2027, 6, 1),
        ),
      );
      await model.save(
        SavingsGoal(
          id: 'soon',
          name: 'Car',
          target: 100,
          deadline: DateTime(2027, 2, 1),
        ),
      );
      expect(model.nearestGoal!.id, 'soon');
      await model.contribute('soon', 50);
      expect(SavingsModel(prefs).nearestGoal!.deadline, DateTime(2027, 2, 1));
      await model.contribute('soon', 50);
      expect(model.nearestGoal!.id, 'later');
      await model.save(
        const SavingsGoal(id: 'later', name: 'Trip', target: 200),
      );
      expect(
        SavingsModel(prefs).goals.firstWhere((g) => g.id == 'later').deadline,
        isNull,
      );
      expect(model.nearestGoal!.id, 'no-date');
    },
  );

  testWidgets('Home goal opens savings and respects hidden amounts', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'hide_amounts': true});
    final prefs = await SharedPreferences.getInstance();
    await SavingsModel(prefs).save(
      SavingsGoal(
        id: '1',
        name: 'My trip',
        target: 200,
        saved: 25,
        deadline: DateTime(2027, 2, 1),
      ),
    );
    await tester.pumpWidget(MoneyMateApp(preferences: prefs));
    await tester.ensureVisible(find.byKey(const ValueKey('home-savings')));
    await tester.pumpAndSettle();
    expect(find.text('My trip'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(SavingsHomeCard),
        matching: find.byType(LinearProgressIndicator),
      ),
      findsNothing,
    );
    await tester.tap(find.byKey(const ValueKey('home-savings')));
    await tester.pumpAndSettle();
    expect(find.byType(SavingsScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final language in ['ru', 'kk']) {
    for (final brightness in Brightness.values) {
      testWidgets('Goals fit narrow screens: $language $brightness', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(const Size(320, 740));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final model = SavingsModel();
        await model.save(
          const SavingsGoal(
            id: '1',
            name: 'Долгожданное путешествие',
            target: 250000,
            saved: 75000,
          ),
        );
        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: model,
            child: AppSettings(
              languageCode: language,
              currencySymbol: '₸',
              child: MaterialApp(
                theme: AppTheme.build(brightness),
                home: const SavingsScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView), const Offset(0, -400));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.drag(find.byType(ListView), const Offset(0, 800));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('new-goal')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
  test(
    'Goals persist, concurrent contributions accumulate, editing and deleting persist',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final model = SavingsModel(prefs);
      await model.save(const SavingsGoal(id: '1', name: 'Laptop', target: 100));
      await Future.wait([model.contribute('1', 40), model.contribute('1', 75)]);
      final restored = SavingsModel(prefs).goals.single;
      expect(restored.saved, 115);
      expect(restored.completed, isTrue);
      expect(restored.progress, 1);
      await expectLater(model.contribute('1', double.nan), throwsArgumentError);
      await expectLater(model.contribute('1', -5), throwsArgumentError);
      await model.save(
        const SavingsGoal(
          id: '1',
          name: 'Trip',
          target: 200,
          saved: 50,
          style: 2,
        ),
      );
      expect(SavingsModel(prefs).goals.single.name, 'Trip');
      await model.remove('1');
      expect(SavingsModel(prefs).goals, isEmpty);
    },
  );
  test('Invalid saved records do not discard valid goals', () async {
    SharedPreferences.setMockInitialValues({
      'savings_goals_v1': jsonEncode([
        {'id': 'bad', 'target': -1},
        const SavingsGoal(id: 'ok', name: 'Trip', target: 200).toJson(),
      ]),
    });
    final prefs = await SharedPreferences.getInstance();
    expect(SavingsModel(prefs).goals.single.id, 'ok');
  });
  testWidgets(
    'Create, validate, contribute and reach a goal on a narrow phone',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 740));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const MoneyMateApp());
      final context = tester.element(find.byType(HomeScreen));
      final model = context.read<SavingsModel>();
      final finances = context.read<TransactionsModel>();
      await tester.tap(find.text('Budget'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('open-savings')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byKey(const ValueKey('open-savings')));
      await tester.pumpAndSettle();
      expect(find.byType(SavingsScreen), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('new-goal')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('goal-name')), 'Laptop');
      await tester.enterText(find.byKey(const ValueKey('goal-target')), '-1');
      await tester.dragUntilVisible(
        find.text('Save goal'),
        find.byType(ListView).last,
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save goal'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a positive amount'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('goal-target')),
        '100,50',
      );
      await tester.dragUntilVisible(
        find.text('Save goal'),
        find.byType(ListView).last,
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save goal'));
      await tester.pumpAndSettle();
      expect(model.goals.single.target, 100.5);
      await tester.scrollUntilVisible(
        find.text('Add savings'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Add savings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add savings'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('goal-target')), '110');
      await tester.tap(find.widgetWithText(FilledButton, 'Add savings'));
      await tester.pumpAndSettle();
      expect(model.goals.single.saved, 110);
      expect(find.text('Goal achieved!'), findsOneWidget);
      expect(finances.balance, 0);
      expect(tester.takeException(), isNull);
    },
  );
}
