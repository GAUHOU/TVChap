import 'package:flutter/material.dart';

import '../../app/app_theme_preference.dart';

/// Shared surfaces and text colors for screens that use custom TVChap widgets.
/// These getters follow the persisted app theme and rebuild with the app root.
class TvChapPalette {
  TvChapPalette._();

  static bool get dark => AppThemePreference.instance.isDarkMode;
  static Color get background =>
      dark ? const Color(0xFF0B1220) : const Color(0xFFF7F8FC);
  static Color get surface => dark ? const Color(0xFF121D2E) : Colors.white;
  static Color get surfaceRaised =>
      dark ? const Color(0xFF1A2940) : const Color(0xFFF0F3FA);
  static Color get outline =>
      dark ? const Color(0xFF34445F) : const Color(0xFFE3E8F2);
  static Color get text =>
      dark ? const Color(0xFFF1F5FC) : const Color(0xFF102A55);
  static Color get muted =>
      dark ? const Color(0xFFB4C0D3) : const Color(0xFF63728E);
  static Color get primary =>
      dark ? const Color(0xFF3266A8) : const Color(0xFF183D77);
  static Color get field =>
      dark ? const Color(0xFF202D42) : const Color(0xFFEEF1F7);
  static Color get infoSurface =>
      dark ? const Color(0xFF1B2E4A) : const Color(0xFFEAF1FF);
  static Color get successSurface =>
      dark ? const Color(0xFF18382B) : const Color(0xFFEAF7ED);
  static Color get successText =>
      dark ? const Color(0xFF9AE6B4) : const Color(0xFF205D35);
  static Color get warningSurface =>
      dark ? const Color(0xFF3A3020) : const Color(0xFFFFF6E4);
  static Color get warningText =>
      dark ? const Color(0xFFFFD98A) : const Color(0xFF715000);
}
