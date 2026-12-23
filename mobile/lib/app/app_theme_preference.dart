import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AppThemePreference extends ChangeNotifier {
  AppThemePreference._();

  static final instance = AppThemePreference._();
  static const _storage = FlutterSecureStorage();
  static const _key = 'tvchap.theme_mode';

  bool _darkMode = false;
  bool get isDarkMode => _darkMode;

  Future<void> load() async {
    try {
      _darkMode = await _storage.read(key: _key) == 'dark';
    } on Object {
      _darkMode = false;
    }
  }

  Future<void> setDarkMode(bool enabled) async {
    if (_darkMode == enabled) return;
    _darkMode = enabled;
    notifyListeners();
    try {
      await _storage.write(key: _key, value: enabled ? 'dark' : 'light');
    } on Object {
      // Keep the choice for the current app session if secure storage fails.
    }
  }
}
