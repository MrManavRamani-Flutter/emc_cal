import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'core/app_theme.dart';
import 'data/database_helper.dart';
import 'mobile/mobile_home_shell.dart';
import 'providers/production_provider.dart';
import 'screens/main_layout.dart';
import 'screens/splash_screen.dart';
import 'services/backup/auto_backup_scheduler.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final isMobile = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
  if (isMobile) {
    DatabaseHelper.instance.isReadOnlyMode = true;
  } else if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    // Initialize SQLite FFI for Windows/macOS/Linux desktop
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    AutoBackupScheduler.instance.start();
  }

  runApp(const EmbroideryCalculatorApp());
}

class EmbroideryCalculatorApp extends StatelessWidget {
  final bool skipSplash;
  const EmbroideryCalculatorApp({super.key, this.skipSplash = false});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ProductionProvider()),
      ],
      child: Consumer<ProductionProvider>(
        builder: (context, provider, child) {
          final isDark = provider.settings.isDarkMode;
          final accent = AppTheme.parseColor(provider.settings.themeColorHex);

            final fontScale = provider.settings.fontScale;
            final density = fontScale <= 0.92
                ? VisualDensity.compact
                : (fontScale >= 1.15 ? VisualDensity.comfortable : VisualDensity.standard);

            return MaterialApp(
              title: 'All Over Task',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.getTheme(isDark: false, accentColor: accent).copyWith(visualDensity: density),
              darkTheme: AppTheme.getTheme(isDark: true, accentColor: accent).copyWith(visualDensity: density),
              themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
              builder: (context, child) {
                return MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(provider.settings.fontScale * 0.94),
                  ),
                  child: child ?? const SizedBox.shrink(),
                 );
              },
              home: (!kIsWeb && (Platform.isAndroid || Platform.isIOS))
                  ? const MobileHomeShell()
                  : (skipSplash ? const MainLayout() : const SplashScreen()),
            );
        },
      ),
    );
  }
}
