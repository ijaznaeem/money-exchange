import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'src/database.dart';
import 'src/login_screen.dart';
import 'src/localization.dart';
import 'src/shell.dart';
import 'src/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppDatabase.instance.database;
  final language = await LanguageController.load();
  runApp(AkmalExchangeApp(language: language));
}

class AkmalExchangeApp extends StatelessWidget {
  final LanguageController language;
  const AkmalExchangeApp({super.key, required this.language});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: language,
      builder: (context, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Akmal Currency Exchange',
        theme: AppTheme.dark.copyWith(
          textTheme: GoogleFonts.interTextTheme(AppTheme.dark.textTheme),
        ),
        home: Builder(
          builder: (navigatorContext) => LoginScreen(
            language: language,
            onAuthenticated: (user) =>
                Navigator.of(navigatorContext).pushReplacement(
                  MaterialPageRoute(
                    builder: (_) => AppShell(user: user, language: language),
                  ),
                ),
          ),
        ),
      ),
    );
  }
}
