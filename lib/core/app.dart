import 'package:flutter/material.dart';
import '../screens/auth_screen.dart';

class SpaceShareApp extends StatelessWidget {
  const SpaceShareApp({super.key});

  static const navy = Color(0xFF12345A);
  static const teal = Color(0xFF159D98);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SpaceShare',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: navy),
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: navy,
          centerTitle: false,
        ),
      ),
      home: const AuthScreen(),
    );
  }
}
