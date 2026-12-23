import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/home_screen.dart';
import 'viewmodels/watch_viewmodel.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  

  @override
  Widget build(BuildContext context) {
    final lightScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF275E73),
      brightness: Brightness.light,
    ).copyWith(
      primary: const Color(0xFF275E73),
      onPrimary: Colors.white,
      secondary: const Color(0xFFB86B4F),
      onSecondary: Colors.white,
      tertiary: const Color(0xFF4A7C8C),
      surface: const Color(0xFFFFFEFA),
      onSurface: const Color(0xFF1F272E),
      onSurfaceVariant: const Color(0xFF566571),
      surfaceContainerHighest: const Color(0xFFE7ECF0),
      outlineVariant: const Color(0xFFD2DCE2),
    );

    // Tema gelap biru laut malam (tanpa hijau gelap / ungu).
    final darkScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF2D76A8),
      brightness: Brightness.dark,
    ).copyWith(
      primary: const Color(0xFF7CC4EC),
      onPrimary: const Color(0xFF062336),
      secondary: const Color(0xFFE5A27A),
      onSecondary: const Color(0xFF331C0E),
      tertiary: const Color(0xFF589FCC),
      surface: const Color(0xFF142B42),
      onSurface: const Color(0xFFEAF3FA),
      onSurfaceVariant: const Color(0xFF9EB6CA),
      surfaceContainerHighest: const Color(0xFF1F3C58),
      outlineVariant: const Color(0xFF2D5170),
    );

    return ChangeNotifierProvider(
      create: (_) => WatchViewModel()
        ..loadItems()
        ..loadThemePreference(),
      child: Consumer<WatchViewModel>(
        builder: (context, viewModel, _) {
          return MaterialApp(
            title: 'Watched',
            debugShowCheckedModeBanner: false,
            themeMode: viewModel.isDarkMode ? ThemeMode.dark : ThemeMode.light,
            themeAnimationDuration: const Duration(milliseconds: 280),
            themeAnimationCurve: Curves.easeOutCubic,
            theme: ThemeData(
              useMaterial3: true,
              colorScheme: lightScheme,
              scaffoldBackgroundColor: const Color(0xFFF6F2EA),
              appBarTheme: const AppBarTheme(
                backgroundColor: Color(0xFFF6F2EA),
                foregroundColor: Color(0xFF1F272E),
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                scrolledUnderElevation: 0,
              ),
              navigationBarTheme: NavigationBarThemeData(
                backgroundColor: const Color(0xFFF6F2EA),
                surfaceTintColor: Colors.transparent,
                indicatorColor: const Color(0xFF275E73).withValues(alpha: 0.14),
              ),
              navigationRailTheme: NavigationRailThemeData(
                backgroundColor: Colors.transparent,
                indicatorColor: const Color(0xFF275E73).withValues(alpha: 0.14),
              ),
              dividerColor: const Color(0xFFD2DCE2).withValues(alpha: 0.7),
            ),
            darkTheme: ThemeData(
              useMaterial3: true,
              colorScheme: darkScheme,
              scaffoldBackgroundColor: const Color(0xFF0A1929),
              appBarTheme: const AppBarTheme(
                backgroundColor: Color(0xFF0A1929),
                foregroundColor: Color(0xFFEAF3FA),
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                scrolledUnderElevation: 0,
              ),
              navigationBarTheme: NavigationBarThemeData(
                backgroundColor: const Color(0xFF0B1C2E),
                surfaceTintColor: Colors.transparent,
                indicatorColor: const Color(0xFF7CC4EC).withValues(alpha: 0.18),
              ),
              navigationRailTheme: NavigationRailThemeData(
                backgroundColor: Colors.transparent,
                indicatorColor: const Color(0xFF7CC4EC).withValues(alpha: 0.18),
              ),
              dividerColor: const Color(0xFF2D5170).withValues(alpha: 0.6),
            ),
            home: const HomeScreen(),
          );
        },
      ),
    );
  }
}
