// ignore_for_file: avoid_hardcoded_strings_in_widgets
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: const Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Something went wrong while starting the app. '
              'Please close it and try again.',
              key: Key('startup_error_message'),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
