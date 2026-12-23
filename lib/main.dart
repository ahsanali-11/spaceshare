import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/firebase_service.dart';
import 'data/local_database.dart';
import 'data/repository.dart';
import 'firebase_options.dart';
import 'providers/app_providers.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  // Flutter needs to be ready before we call native services like Firebase.
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Create one database and repository so every screen shares the same data.
  final database = LocalDatabase();
  final repository = SpaceShareRepository(
    local: database,
    remote: FirebaseService(),
  );

  // A signed-in renter can reopen cached listings even without a network.
  final renter = await repository.cachedProfile();
  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(database),
        currentUserProvider.overrideWith((ref) => renter),
        repositoryProvider.overrideWithValue(repository),
      ],
      child: const SpaceShareApp(),
    ),
  );
}

// Keeping the theme here gives every screen the same default colours and spacing.
class SpaceShareApp extends ConsumerWidget {
  const SpaceShareApp({super.key});

  static const navy = Color(0xFF12345A);
  static const teal = Color(0xFF00756F);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.read(currentUserProvider);
    return MaterialApp(
      title: 'SpaceShare',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: teal)
            .copyWith(primary: teal, onPrimary: Colors.white, onSurface: navy),
        navigationBarTheme: const NavigationBarThemeData(
            backgroundColor: Colors.white,
            indicatorColor: Color(0xFFD4F2EE),
            height: 68),
        chipTheme: const ChipThemeData(
            selectedColor: Color(0xFFD4F2EE), showCheckmark: false),
        snackBarTheme: const SnackBarThemeData(
            behavior: SnackBarBehavior.floating, backgroundColor: navy),
        scaffoldBackgroundColor: const Color(0xFFF4F7FB),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: navy,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            color: navy,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 14,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(88, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
      home: user == null ? const AuthScreen() : HomeScreen(user: user),
    );
  }
}
