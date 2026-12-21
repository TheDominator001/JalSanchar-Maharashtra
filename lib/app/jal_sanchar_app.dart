import 'package:flutter/material.dart';

import '../core/settings/app_settings.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class JalSancharApp extends StatelessWidget {
  const JalSancharApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppSettings.themeMode,
      builder: (context, mode, _) => MaterialApp.router(
        title: 'Jal Sanchar Maharashtra',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: mode,
        routerConfig: appRouter,
      ),
    );
  }
}
