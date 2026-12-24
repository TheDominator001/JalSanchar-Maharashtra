import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_theme.dart';
import '../../core/l10n/strings.dart';

/// Who made the app. Write the name between the quotes to show a "Designed
/// and developed by" line on the start screen; while it is empty, the line
/// is hidden.
const String developerName = '';

/// Shown for a moment when the app opens. A tap skips it.
class StartScreen extends StatefulWidget {
  final String developer;

  const StartScreen({super.key, this.developer = developerName});

  static const Duration duration = Duration(milliseconds: 2500);

  @override
  State<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends State<StartScreen> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(StartScreen.duration, _open);
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  void _open() {
    _timer.cancel();
    if (mounted) context.go('/welcome');
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _open,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0, 0.45],
                colors: [AppTheme.sky, Colors.white],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SafeArea(
                    bottom: false,
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: _name(),
                      ),
                    ),
                  ),
                ),
                if (widget.developer.trim().isNotEmpty) _credit(),
                SvgPicture.asset(
                  'assets/images/village_line.svg',
                  fit: BoxFit.fitWidth,
                  excludeFromSemantics: true,
                ),
                SizedBox(height: MediaQuery.paddingOf(context).bottom),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _name() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SvgPicture.asset(
          'assets/images/logo.svg',
          height: 150,
          excludeFromSemantics: true,
        ),
        const SizedBox(height: 12),
        Text(
          tx('Jal Sanchar'),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 46,
            height: 1.25,
            fontWeight: FontWeight.w700,
            color: AppTheme.primary,
          ),
        ),
        Text(
          tx('Maharashtra'),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: AppTheme.dark,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          tx('Water information for your village and city'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 19, color: AppTheme.dark),
        ),
      ],
    );
  }

  Widget _credit() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      child: Text(
        '${tx('Designed and developed by')}\n${widget.developer.trim()}',
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 16, color: AppTheme.dark),
      ),
    );
  }
}
