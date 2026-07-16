import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'src/database.dart';
import 'src/backup_service.dart';
import 'src/login_screen.dart';
import 'src/localization.dart';
import 'src/shell.dart';
import 'src/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final language = await LanguageController.load();
  if (await BackupService.needsStorageAccess()) {
    runApp(BackupPermissionApp(language: language));
    return;
  }
  await _initializeData();
  runApp(AkmalExchangeApp(language: language));
}

Future<void> _initializeData() async {
  await BackupService.restoreIfNeeded();
  await AppDatabase.instance.database;
  await BackupService.scheduleDaily();
}

class BackupPermissionApp extends StatefulWidget {
  final LanguageController language;
  const BackupPermissionApp({super.key, required this.language});
  @override
  State<BackupPermissionApp> createState() => _BackupPermissionAppState();
}

class _BackupPermissionAppState extends State<BackupPermissionApp>
    with WidgetsBindingObserver {
  bool loading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _continueIfGranted();
  }

  Future<void> _continueIfGranted() async {
    if (loading || await BackupService.needsStorageAccess()) return;
    setState(() => loading = true);
    await _initializeData();
    runApp(AkmalExchangeApp(language: widget.language));
  }

  @override
  Widget build(BuildContext context) {
    final l = L(widget.language.value);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.folder_copy_outlined,
                          size: 52,
                          color: AppColors.brassStrong,
                        ),
                        const SizedBox(height: 18),
                        Text(
                          l.t(
                            'Protect your local data',
                            'Protege tus datos locales',
                          ),
                          style: const TextStyle(
                            fontFamily: 'serif',
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          l.t(
                            'Allow file access so the app can find and restore backups in Documents after reinstall. The app only manages its Akmal Currency Exchange backup folder.',
                            'Permite el acceso a archivos para encontrar y restaurar copias en Documentos después de reinstalar. La aplicación solo gestiona su carpeta de copias Akmal Currency Exchange.',
                          ),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.dim,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 22),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: loading
                                ? null
                                : BackupService.requestStorageAccess,
                            icon: const Icon(Icons.settings_outlined),
                            label: Padding(
                              padding: const EdgeInsets.all(13),
                              child: Text(
                                l.t(
                                  'Allow backup folder access',
                                  'Permitir acceso a copias',
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (loading) ...[
                          const SizedBox(height: 18),
                          const CircularProgressIndicator(),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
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
