import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'ui/studio_screen.dart';

final ValueNotifier<ThemeMode> appThemeMode =
    ValueNotifier<ThemeMode>(ThemeMode.light);

// Grade 1: true-black dark variant (pure #000000 scaffold) alongside the
// regular dark theme. Persisted separately so it survives restarts.
final ValueNotifier<bool> appTrueBlackMode = ValueNotifier<bool>(false);

Future<void> saveAppTrueBlackMode(bool value) async {
  try {
    final docsDir = await getApplicationDocumentsDirectory();
    final file = File(p.join(docsDir.path, 'qalamix_true_black.txt'));
    await file.writeAsString(value ? 'true' : 'false');
  } catch (_) {}
}

Future<void> saveAppThemeMode(ThemeMode mode) async {
  try {
    final docsDir = await getApplicationDocumentsDirectory();
    final file = File(p.join(docsDir.path, 'qalamix_theme_mode.txt'));
    final value = mode == ThemeMode.dark
        ? 'dark'
        : (mode == ThemeMode.system ? 'system' : 'light');
    await file.writeAsString(value);
  } catch (_) {}
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // L3: bound the image cache below Flutter's defaults (1000 images /
  // 100 MB) for 2 GB phones. Full-res photos are downscaled at pick /
  // import instead — the limit is never raised to "fix" them.
  PaintingBinding.instance.imageCache.maximumSize = 200;
  PaintingBinding.instance.imageCache.maximumSizeBytes = 64 * 1024 * 1024;
  try {
    final docsDir = await getApplicationDocumentsDirectory();
    final file = File(p.join(docsDir.path, 'qalamix_theme_mode.txt'));
    if (file.existsSync()) {
      final raw = file.readAsStringSync().trim();
      if (raw == 'dark') {
        appThemeMode.value = ThemeMode.dark;
      } else if (raw == 'system') {
        appThemeMode.value = ThemeMode.system;
      } else {
        appThemeMode.value = ThemeMode.light;
      }
    }
  } catch (_) {}
  try {
    final docsDir = await getApplicationDocumentsDirectory();
    final file = File(p.join(docsDir.path, 'qalamix_true_black.txt'));
    if (file.existsSync()) {
      appTrueBlackMode.value = file.readAsStringSync().trim() == 'true';
    }
  } catch (_) {}

  final isDarkStart = appThemeMode.value == ThemeMode.dark;
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: isDarkStart ? Brightness.light : Brightness.dark,
    systemNavigationBarColor:
        isDarkStart ? const Color(0xFF1C1917) : Colors.white,
    systemNavigationBarIconBrightness:
        isDarkStart ? Brightness.light : Brightness.dark,
  ));
  runApp(const QalamixApp());
}

class QalamixApp extends StatelessWidget {
  const QalamixApp({super.key});

  @override
  Widget build(BuildContext context) {
    const amberNib = Color(0xFFF59E0B);
    const amberDark = Color(0xFFFBBF24);
    const inkOnAmber = Color(0xFF1C1917);

    final lightTheme = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFFFFBEB),
      fontFamily: 'PlusJakartaSans',
      colorScheme: const ColorScheme.light(
        primary: amberNib,
        onPrimary: inkOnAmber,
        secondary: Color(0xFFB45309),
        onSecondary: Colors.white,
        surface: Colors.white,
        onSurface: Color(0xFF1C1917),
        onSurfaceVariant: Color(0xFF57534E),
        outline: Color(0xFFD6D0C4),
        outlineVariant: Color(0xFFE7E2D8),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: amberNib,
          foregroundColor: inkOnAmber,
        ),
      ),
      cardTheme: CardTheme(
        elevation: 0,
        color: Colors.white,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFFE7E2D8)),
        ),
      ),
      appBarTheme: const AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Color(0xFF1C1917),
        surfaceTintColor: Colors.transparent,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 88,
        elevation: 0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final sel = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: sel ? const Color(0xFFD97706) : const Color(0xFF78716C),
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final sel = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 19,
            color: sel ? const Color(0xFFD97706) : const Color(0xFF78716C),
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFFAF8F4),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE7E2D8)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE7E2D8)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: amberNib, width: 1.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1C1917),
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );

    final darkTheme = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF0C0A09),
      fontFamily: 'PlusJakartaSans',
      colorScheme: const ColorScheme.dark(
        primary: amberNib,
        onPrimary: inkOnAmber,
        secondary: amberDark,
        onSecondary: inkOnAmber,
        surface: Color(0xFF1C1917),
        onSurface: Color(0xFFFAFAF9),
        onSurfaceVariant: Color(0xFFD6D3D1),
        outline: Color(0xFF44403C),
        outlineVariant: Color(0xFF292524),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: amberNib,
          foregroundColor: inkOnAmber,
        ),
      ),
      cardTheme: CardTheme(
        elevation: 0,
        color: const Color(0xFF1C1917),
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFF292524)),
        ),
      ),
      appBarTheme: const AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Color(0xFF1C1917),
        foregroundColor: Color(0xFFFAFAF9),
        surfaceTintColor: Colors.transparent,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 88,
        elevation: 0,
        backgroundColor: const Color(0xFF1C1917),
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final sel = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: sel ? amberDark : const Color(0xFFA8A29E),
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final sel = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 19,
            color: sel ? amberDark : const Color(0xFFA8A29E),
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF0C0A09),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF44403C)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF44403C)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: amberDark, width: 1.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1C1917),
        contentTextStyle:
            const TextStyle(color: Color(0xFFFAFAF9), fontSize: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );

    // Grade 1: true-black dark variant — pure #000000 scaffold with the
    // same amber accents, derived from darkTheme so the two stay in sync.
    final trueBlackTheme = darkTheme.copyWith(
      scaffoldBackgroundColor: Colors.black,
      colorScheme: darkTheme.colorScheme.copyWith(
        surface: const Color(0xFF101114),
        outline: const Color(0xFF26292F),
        outlineVariant: const Color(0xFF1B1E24),
      ),
      cardTheme: darkTheme.cardTheme.copyWith(
        color: const Color(0xFF101114),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFF1B1E24)),
        ),
      ),
      appBarTheme: darkTheme.appBarTheme.copyWith(
        backgroundColor: Colors.black,
      ),
      navigationBarTheme: darkTheme.navigationBarTheme.copyWith(
        backgroundColor: Colors.black,
      ),
      inputDecorationTheme: darkTheme.inputDecorationTheme.copyWith(
        fillColor: Colors.black,
      ),
    );

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appThemeMode,
      builder: (context, mode, _) {
        return ValueListenableBuilder<bool>(
          valueListenable: appTrueBlackMode,
          builder: (context, trueBlack, _) {
            final isDark = mode == ThemeMode.dark ||
                (mode == ThemeMode.system &&
                    MediaQuery.platformBrightnessOf(context) ==
                        Brightness.dark);
            final useTrueBlack = isDark && trueBlack;
            SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness:
                  isDark ? Brightness.light : Brightness.dark,
              systemNavigationBarColor: useTrueBlack
                  ? Colors.black
                  : (isDark ? const Color(0xFF1C1917) : Colors.white),
              systemNavigationBarIconBrightness:
                  isDark ? Brightness.light : Brightness.dark,
            ));
            return MaterialApp(
              title: 'Qalamix',
              debugShowCheckedModeBanner: false,
              themeMode: mode,
              theme: lightTheme,
              darkTheme: useTrueBlack ? trueBlackTheme : darkTheme,
              home: const StudioScreen(),
            );
          },
        );
      },
    );
  }
}
