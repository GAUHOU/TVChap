import 'package:flutter/services.dart';

class AppConfig {
  AppConfig._();

  static String? _apiBaseUrl;

  static String get apiBaseUrl {
    final value = _apiBaseUrl;
    if (value == null) {
      throw StateError('Configuration mobile non chargée.');
    }
    return value;
  }

  static Future<void> load() async {
    final contents = await rootBundle.loadString('.env');
    for (final rawLine in contents.split(RegExp(r'\r?\n'))) {
      final line = rawLine.trim();
      if (line.isEmpty || line.startsWith('#')) continue;

      final separator = line.indexOf('=');
      if (separator <= 0) continue;

      final key = line.substring(0, separator).trim();
      if (key != 'API_BASE_URL') continue;

      var value = line.substring(separator + 1).trim();
      if (value.length >= 2 &&
          ((value.startsWith('"') && value.endsWith('"')) ||
              (value.startsWith("'") && value.endsWith("'")))) {
        value = value.substring(1, value.length - 1);
      }

      final uri = Uri.tryParse(value);
      if (uri == null ||
          !uri.hasScheme ||
          !uri.hasAuthority ||
          !const {'http', 'https'}.contains(uri.scheme)) {
        throw FormatException('API_BASE_URL invalide dans mobile/.env.');
      }

      _apiBaseUrl = value.replaceFirst(RegExp(r'/+$'), '');
      return;
    }

    throw const FormatException('API_BASE_URL absent de mobile/.env.');
  }
}
