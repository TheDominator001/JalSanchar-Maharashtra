import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../core/settings/app_settings.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class JalSancharApp extends StatefulWidget {
  const JalSancharApp({super.key});

  @override
  State<JalSancharApp> createState() => _JalSancharAppState();
}

class _JalSancharAppState extends State<JalSancharApp> {
  @override
  void initState() {
    super.initState();
    AppSettings.themeMode.addListener(_repaint);
  }

  @override
  void dispose() {
    AppSettings.themeMode.removeListener(_repaint);
    super.dispose();
  }

  /// Screens read their colours from [AppTheme] and not from the theme, so
  /// every open screen has to be built again when white or black is chosen.
  void _repaint() {
    void rebuild(Element element) {
      element.markNeedsBuild();
      element.visitChildren(rebuild);
    }

    (context as Element).visitChildren(rebuild);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: AppSettings.language,
      builder: (context, language, _) => ValueListenableBuilder<ThemeMode>(
        valueListenable: AppSettings.themeMode,
        builder: (context, mode, _) => MaterialApp.router(
          // A new key rebuilds every screen when the language changes.
          key: ValueKey(language),
          title: 'Jal Sanchar Maharashtra',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.blackTheme,
          themeAnimationDuration: Duration.zero,
          themeMode: mode,
          locale: Locale(language),
          supportedLocales: const [Locale('en'), Locale('hi'), Locale('mr')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          routerConfig: appRouter,
        ),
      ),
    );
  }
}
