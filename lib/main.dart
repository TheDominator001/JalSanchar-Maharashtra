
import 'package:flutter/material.dart';

import 'app/jal_sanchar_app.dart';
import 'core/firebase/firebase_service.dart';
import 'core/settings/app_settings.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await FirebaseService.initialize(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await AppSettings.load();

  runApp(const JalSancharApp());
}
