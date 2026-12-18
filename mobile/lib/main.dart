import 'package:flutter/material.dart';

import 'app/tvchap_app.dart';
import 'core/config/app_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppConfig.load();
  runApp(const TVChapApp());
}
