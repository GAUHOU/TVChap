import 'package:country_picker/country_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_theme_preference.dart';
import '../features/onboarding/splash_screen.dart';

class TVChapApp extends StatelessWidget {
  const TVChapApp({super.key});

  static const _accent = Color(0xFF183D77);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppThemePreference.instance,
      builder: (context, _) => MaterialApp(
        title: 'TVChap',
        locale: const Locale('fr'),
        supportedLocales: const [Locale('fr')],
        localizationsDelegates: const [
          CountryLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        debugShowCheckedModeBanner: false,
        themeMode: AppThemePreference.instance.isDarkMode
            ? ThemeMode.dark
            : ThemeMode.light,
        theme: _buildTheme(Brightness.light),
        darkTheme: _buildTheme(Brightness.dark),
        home: const SplashScreen(),
      ),
    );
  }

  ThemeData _buildTheme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: _accent,
      brightness: brightness,
      surface: dark ? const Color(0xFF101827) : Colors.white,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: dark
          ? const Color(0xFF0B1220)
          : const Color(0xFFF7F8FC),
      appBarTheme: AppBarTheme(
        backgroundColor: dark ? const Color(0xFF101827) : Colors.white,
        foregroundColor: dark
            ? const Color(0xFFF4F7FF)
            : const Color(0xFF102A55),
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: dark ? const Color(0xFF172235) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: dark ? const Color(0xFF172235) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(13)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? const Color(0xFF202D42) : const Color(0xFFEEF1F7),
        hintStyle: TextStyle(
          color: dark ? const Color(0xFFADB9CE) : const Color(0xFF687794),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(
            color: dark ? const Color(0xFF34445F) : const Color(0xFFE4E8F1),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: _accent),
        ),
      ),
    );
  }
}
