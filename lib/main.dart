// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'currency_service.dart';
import 'database_helper.dart';
import 'screens/auth_screens.dart';
import 'screens/main_shell.dart';
import 'services.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_FR', null);
  await DatabaseHelper.initDatabaseFactory();
  await CurrencyService.instance.init();
  await SessionService.loadPreferences();

  try {
    await AuthService.seedDefaultAccount();
  } catch (e) {
    debugPrint('Seed account error: $e');
  }

  runApp(const SpendWiseApp());
}

class SpendWiseApp extends StatefulWidget {
  const SpendWiseApp({super.key});

  @override
  State<SpendWiseApp> createState() => _SpendWiseAppState();
}

class _SpendWiseAppState extends State<SpendWiseApp> {
  int _screen = 0;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: CurrencyService.instance,
      builder: (context, _) {
        final cs = CurrencyService.instance;
        return MaterialApp(
          title: 'SpendWise',
          debugShowCheckedModeBanner: false,
          theme: buildLightTheme(),
          darkTheme: buildDarkTheme(),
          themeMode: cs.darkMode ? ThemeMode.dark : ThemeMode.light,
          home: _buildHome(),
        );
      },
    );
  }

  Widget _buildHome() {
    switch (_screen) {
      case 0:
        return WelcomeScreen(
          onLogin: () => setState(() => _screen = 1),
          onRegister: () => setState(() => _screen = 2),
        );
      case 1:
        return LoginScreen(
          onBack: () => setState(() => _screen = 0),
          onGoRegister: () => setState(() => _screen = 2),
          onLoggedIn: () => setState(() => _screen = 3),
        );
      case 2:
        return RegisterScreen(
          onBack: () => setState(() => _screen = 0),
          onRegistered: () => setState(() => _screen = 3),
        );
      default:
        return MainShell(
          onLogout: () => setState(() => _screen = 0),
        );
    }
  }
}