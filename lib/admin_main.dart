import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app/theme/app_theme.dart';

import 'firebase_options.dart';
import 'features/admin/presentation/screens/admin_login_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(const JalSancharAdminApp());
}

class JalSancharAdminApp extends StatelessWidget {
  const JalSancharAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Jal Sanchar Government Portal',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const AdminLoginScreen(),
    );
  }
}
