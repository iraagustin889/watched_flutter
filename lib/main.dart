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
      seedColor: const Color(0xFF2E667A),
      brightness: Brightness.light,
      primary: const Color(0xFF2E667A),
      secondary: const Color(0xFFB86E52),
      surface: const Color(0xFFFFFDF8),
      onSurface: const Color(0xFF232629),
    );

    final darkScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF87BFC9),
      brightness: Brightness.dark,
      primary: const Color(0xFF87BFC9),
      secondary: const Color(0xFFD99B82),
      surface: const Color(0xFF22252A),
      onSurface: const Color(0xFFF0EDE7),
    );

    return ChangeNotifierProvider(
      create: (_) => WatchViewModel()..loadItems(),
      child: MaterialApp(
        title: 'Watched',
        debugShowCheckedModeBanner: false,
        themeMode: ThemeMode.system,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: lightScheme,
          scaffoldBackgroundColor: const Color(0xFFF7F3EC),
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFFF7F3EC),
            foregroundColor: Color(0xFF232629),
            elevation: 0,
            scrolledUnderElevation: 0,
          ),
        ),
        darkTheme: ThemeData(
          useMaterial3: true,
          colorScheme: darkScheme,
          scaffoldBackgroundColor: const Color(0xFF17191C),
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFF17191C),
            foregroundColor: Color(0xFFF0EDE7),
            elevation: 0,
            scrolledUnderElevation: 0,
          ),
        ),
        home: const HomeScreen(),
      ),
    );
  }
}
