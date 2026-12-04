import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:scoped_model/scoped_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_settings.dart';
import 'widgets/privacy_cover.dart';
import 'app_theme.dart';
import 'home_screen.dart';
import 'models/settings_model.dart';
import 'models/budget_model.dart';
import 'models/savings_model.dart';
import 'models/transactions_model.dart';
import 'models/user_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final preferences = await SharedPreferences.getInstance();
  runApp(MoneyMateApp(preferences: preferences, auth: FirebaseAuth.instance));
}

class MoneyMateApp extends StatefulWidget {
  const MoneyMateApp({super.key, this.preferences, this.auth});
  final SharedPreferences? preferences;
  final FirebaseAuth? auth;

  @override
  State<MoneyMateApp> createState() => _MoneyMateAppState();
}

class _MoneyMateAppState extends State<MoneyMateApp> {
  late final _user = UserModel(widget.preferences, widget.auth);

  @override
  void dispose() {
    _user.close();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _user.recoverAvatarPhoto();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SavingsModel(widget.preferences)),
        ChangeNotifierProvider(create: (_) => BudgetModel(widget.preferences)),
        ChangeNotifierProvider(
          create: (_) => TransactionsModel(widget.preferences),
        ),
        ChangeNotifierProvider(
          create: (_) => SettingsModel(widget.preferences),
        ),
      ],
      child: ScopedModel<UserModel>(
        model: _user,
        child: Consumer<SettingsModel>(
          builder: (context, settings, child) => AppSettings(
            hideAmounts: settings.hideAmounts,
            currencySymbol: settings.currencySymbol,
            languageCode: settings.language,
            child: MaterialApp(
              title: 'MoneyMate',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.build(Brightness.light),
              darkTheme: AppTheme.build(Brightness.dark),
              themeMode: settings.themeMode,
              locale: Locale(settings.language),
              supportedLocales: const [
                Locale('en'),
                Locale('ru'),
                Locale('kk'),
              ],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              builder: (context, child) =>
                  PrivacyCover(enabled: settings.privacyScreen, child: child!),
              home: const HomeScreen(),
            ),
          ),
        ),
      ),
    );
  }
}
