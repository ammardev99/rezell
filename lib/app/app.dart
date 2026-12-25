// app.dart
//
// Root widget of Rezell. Wires theme, themeMode, and the router.

import 'package:flutter/material.dart';

import 'router.dart';
import 'theme.dart';

class RezellApp extends StatelessWidget {
  const RezellApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Rezell — Water Delivery',
      debugShowCheckedModeBanner: false,
      theme: RezellTheme.light(),
      darkTheme: RezellTheme.dark(),
      themeMode: ThemeMode.system,
      initialRoute: AppRouter.splash,
      routes: AppRouter.routes,
    );
  }
}