import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'screens/home_screen.dart';
import 'viewmodels/watch_viewmodel.dart';
import 'widgets/fresh_palettes.dart';

class AppPaletteSpec {
  const AppPaletteSpec({
    required this.name,
    required this.subtitle,
    required this.lightChrome,
    required this.lightChromeBorder,
    this.lightChromeForeground = Colors.white,
    this.isLightChromeBright = false,
    required this.lightBackground,
    required this.lightPrimary,
    required this.lightSecondary,
    this.lightOnSecondary = Colors.white,
    required this.lightSurface,
    required this.lightOutline,
    required this.darkChrome,
    required this.darkChromeBorder,
    required this.darkBackground,
    required this.darkPrimary,
    required this.darkSecondary,
    required this.darkSurface,
    required this.darkOutline,
    this.darkOnSurface = const Color(0xFFF0F6FC),
    this.darkOnSurfaceVariant = const Color(0xFFA6BED2),
  });

  final String name;
  final String subtitle;

  final Color lightChrome;
  final Color lightChromeBorder;
  final Color lightChromeForeground;
  final bool isLightChromeBright;
  final Color lightBackground;
  final Color lightPrimary;
  final Color lightSecondary;
  final Color lightOnSecondary;
  final Color lightSurface;
  final Color lightOutline;

  final Color darkChrome;
  final Color darkChromeBorder;
  final Color darkBackground;
  final Color darkPrimary;
  final Color darkSecondary;
  final Color darkSurface;
  final Color darkOutline;
  final Color darkOnSurface;
  final Color darkOnSurfaceVariant;

   static final List<AppPaletteSpec> presets = freshPalettes;
  static const List<AppPaletteSpec> presetsLama = [
    AppPaletteSpec(
      name: 'Biru Laut',
      subtitle: 'Biru samudra cerah & aksen koral',
      lightChrome: Color(0xFF0E6BA8),
      lightChromeBorder: Color(0xFF095180),
      lightBackground: Color(0xFFE6F3FA),
      lightPrimary: Color(0xFF0E6BA8),
      lightSecondary: Color(0xFFF06449),
      lightSurface: Color(0xFFFFFFFF),
      lightOutline: Color(0xFFB6D2E4),
      darkChrome: Color(0xFF0A3A4A),
      darkChromeBorder: Color(0xFF1B647A),
      darkBackground: Color(0xFF061B24),
      darkPrimary: Color(0xFF22D3EE),
      darkSecondary: Color(0xFFFF7E67),
      darkSurface: Color(0xFF0D2B38),
      darkOutline: Color(0xFF215B70),
      darkOnSurface: Color(0xFFECFEFF),
      darkOnSurfaceVariant: Color(0xFF96C5D1),
    ),
    AppPaletteSpec(
      name: 'Langit & Madu',
      subtitle: 'Biru pastel ceria & kuning madu',
      lightChrome: Color(0xFF2B6CB0),
      lightChromeBorder: Color(0xFF1E4E8C),
      lightBackground: Color(0xFFEBF2FE),
      lightPrimary: Color(0xFF2563EB),
      lightSecondary: Color(0xFFE58E0B),
      lightSurface: Color(0xFFFFFFFF),
      lightOutline: Color(0xFFBFD4F7),
      darkChrome: Color(0xFF1B3E78),
      darkChromeBorder: Color(0xFF3363B3),
      darkBackground: Color(0xFF0D1D3B),
      darkPrimary: Color(0xFF60A5FA),
      darkSecondary: Color(0xFFFACC15),
      darkSurface: Color(0xFF152B54),
      darkOutline: Color(0xFF2E5496),
      darkOnSurface: Color(0xFFF0F7FF),
      darkOnSurfaceVariant: Color(0xFFA7C2E8),
    ),
    AppPaletteSpec(
      name: 'Krem Caramel',
      subtitle: 'Krem latte hangat & coklat karamel',
      lightChrome: Color(0xFF8C4A27),
      lightChromeBorder: Color(0xFF6E381B),
      lightBackground: Color(0xFFF5E9DA),
      lightPrimary: Color(0xFF8C4A27),
      lightSecondary: Color(0xFFD97706),
      lightSurface: Color(0xFFFFFDF9),
      lightOutline: Color(0xFFDEC7AE),
      darkChrome: Color(0xFF4F2B17),
      darkChromeBorder: Color(0xFF7D4527),
      darkBackground: Color(0xFF21130C),
      darkPrimary: Color(0xFFF3A661),
      darkSecondary: Color(0xFFFBBF24),
      darkSurface: Color(0xFF331E14),
      darkOutline: Color(0xFF6E412B),
      darkOnSurface: Color(0xFFFDF3E7),
      darkOnSurfaceVariant: Color(0xFFD6B99E),
    ),
    AppPaletteSpec(
      name: 'Strawberry Milk',
      subtitle: 'Pink susu manis & peach hangat',
      lightChrome: Color(0xFFD6456B),
      lightChromeBorder: Color(0xFFB33254),
      lightBackground: Color(0xFFFCE8EE),
      lightPrimary: Color(0xFFD6456B),
      lightSecondary: Color(0xFFEA7C4D),
      lightSurface: Color(0xFFFFFFFF),
      lightOutline: Color(0xFFF2C2D0),
      darkChrome: Color(0xFF4E1D30),
      darkChromeBorder: Color(0xFF7D314E),
      darkBackground: Color(0xFF1F0B13),
      darkPrimary: Color(0xFFFF85A6),
      darkSecondary: Color(0xFFFFAB82),
      darkSurface: Color(0xFF321320),
      darkOutline: Color(0xFF6E2D46),
      darkOnSurface: Color(0xFFFFF1F5),
      darkOnSurfaceVariant: Color(0xFFDFB4C3),
    ),
    AppPaletteSpec(
      name: 'Clean Korea',
      subtitle: 'Biru langit pastel, putih bersih & madu',
      lightChrome: Color(0xFFCBE4F9),
      lightChromeBorder: Color(0xFF9AC4E8),
      lightChromeForeground: Color(0xFF163C5E),
      isLightChromeBright: true,
      lightBackground: Color(0xFFEEF5FC),
      lightPrimary: Color(0xFF2B7CC4),
      lightSecondary: Color(0xFFF0B429),
      lightOnSecondary: Color(0xFF2E1E00),
      lightSurface: Color(0xFFFFFFFF),
      lightOutline: Color(0xFFBDD6EE),
      darkChrome: Color(0xFF1E3B5C),
      darkChromeBorder: Color(0xFF345E8C),
      darkBackground: Color(0xFF101F33),
      darkPrimary: Color(0xFF7CC4FA),
      darkSecondary: Color(0xFFF4C95D),
      darkSurface: Color(0xFF182E4A),
      darkOutline: Color(0xFF315780),
      darkOnSurface: Color(0xFFF2F8FF),
      darkOnSurfaceVariant: Color(0xFFA7C1DE),
    ),
  ];

  static AppPaletteSpec byIndex(int index) {
    return presets[index.clamp(0, presets.length - 1)];
  }
}

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  ThemeData _buildLightTheme(AppPaletteSpec p) {
    final navSelected = p.lightChromeForeground;
    final navSelectedIcon =
        p.isLightChromeBright ? p.lightChromeForeground : p.lightChrome;
    final navUnselected = p.lightChromeForeground
        .withValues(alpha: p.isLightChromeBright ? 0.68 : 0.82);

    final scheme = ColorScheme.fromSeed(
      seedColor: p.lightPrimary,
      brightness: Brightness.light,
    ).copyWith(
      primary: p.lightPrimary,
      onPrimary: Colors.white,
      primaryContainer: Color.alphaBlend(
        p.lightPrimary.withValues(alpha: 0.16),
        Colors.white,
      ),
      onPrimaryContainer: const Color(0xFF16212B),
      secondary: p.lightSecondary,
      onSecondary: p.lightOnSecondary,
      secondaryContainer: Color.alphaBlend(
        p.lightSecondary.withValues(alpha: 0.18),
        Colors.white,
      ),
      onSecondaryContainer: const Color(0xFF2B1810),
      tertiary: p.lightPrimary,
      surface: p.lightSurface,
      onSurface: const Color(0xFF1B242C),
      onSurfaceVariant: const Color(0xFF50606D),
      surfaceContainerHighest: Color.alphaBlend(
        p.lightPrimary.withValues(alpha: 0.10),
        p.lightBackground,
      ),
      outlineVariant: p.lightOutline,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.lightBackground,
      appBarTheme: AppBarTheme(
        backgroundColor: p.lightChrome,
        foregroundColor: p.lightChromeForeground,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: p.isLightChromeBright
            ? SystemUiOverlayStyle.dark
            : SystemUiOverlayStyle.light,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: Border(
          bottom: BorderSide(color: p.lightChromeBorder, width: 1),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.lightChrome,
        surfaceTintColor: Colors.transparent,
        indicatorColor: p.lightSurface,
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData?>(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? navSelectedIcon
                : navUnselected,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>(
          (states) => TextStyle(
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w800
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? navSelected
                : navUnselected,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: p.lightChrome,
        indicatorColor: p.lightSurface,
        selectedIconTheme: IconThemeData(color: navSelectedIcon),
        unselectedIconTheme: IconThemeData(color: navUnselected),
        selectedLabelTextStyle: TextStyle(
          color: navSelected,
          fontWeight: FontWeight.w800,
          fontSize: 12,
        ),
        unselectedLabelTextStyle: TextStyle(
          color: navUnselected,
          fontWeight: FontWeight.w500,
          fontSize: 12,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.lightSecondary,
        foregroundColor: p.lightOnSecondary,
      ),
      dividerTheme: DividerThemeData(color: p.lightChromeBorder),
      dividerColor: p.lightChromeBorder,
    );
  }

  ThemeData _buildDarkTheme(AppPaletteSpec p) {
    final navSelected = p.darkPrimary;
    final navUnselected = p.darkOnSurface.withValues(alpha: 0.72);

    final scheme = ColorScheme.fromSeed(
      seedColor: p.darkPrimary,
      brightness: Brightness.dark,
    ).copyWith(
      primary: p.darkPrimary,
      onPrimary: p.darkBackground,
      primaryContainer: Color.alphaBlend(
        p.darkPrimary.withValues(alpha: 0.24),
        p.darkSurface,
      ),
      onPrimaryContainer: p.darkOnSurface,
      secondary: p.darkSecondary,
      onSecondary: p.darkBackground,
      secondaryContainer: Color.alphaBlend(
        p.darkSecondary.withValues(alpha: 0.24),
        p.darkSurface,
      ),
      onSecondaryContainer: p.darkOnSurface,
      tertiary: p.darkSecondary,
      surface: p.darkSurface,
      onSurface: p.darkOnSurface,
      onSurfaceVariant: p.darkOnSurfaceVariant,
      surfaceContainerHighest: Color.alphaBlend(
        p.darkPrimary.withValues(alpha: 0.16),
        p.darkSurface,
      ),
      outlineVariant: p.darkOutline,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.darkBackground,
      appBarTheme: AppBarTheme(
        backgroundColor: p.darkChrome,
        foregroundColor: p.darkOnSurface,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: Border(
          bottom: BorderSide(
            color: p.darkPrimary.withValues(alpha: 0.45),
            width: 1.2,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.darkChrome,
        surfaceTintColor: Colors.transparent,
        indicatorColor: p.darkPrimary.withValues(alpha: 0.24),
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData?>(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? navSelected
                : navUnselected,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>(
          (states) => TextStyle(
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w800
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? navSelected
                : navUnselected,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: p.darkChrome,
        indicatorColor: p.darkPrimary.withValues(alpha: 0.24),
        selectedIconTheme: IconThemeData(color: navSelected),
        unselectedIconTheme: IconThemeData(color: navUnselected),
        selectedLabelTextStyle: TextStyle(
          color: navSelected,
          fontWeight: FontWeight.w800,
          fontSize: 12,
        ),
        unselectedLabelTextStyle: TextStyle(
          color: navUnselected,
          fontWeight: FontWeight.w500,
          fontSize: 12,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.darkSecondary,
        foregroundColor: p.darkBackground,
      ),
      dividerTheme: DividerThemeData(color: p.darkChromeBorder),
      dividerColor: p.darkChromeBorder,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => WatchViewModel()
        ..loadItems()
        ..loadThemePreference(),
      child: Consumer<WatchViewModel>(
        builder: (context, viewModel, _) {
          final palette = AppPaletteSpec.byIndex(viewModel.paletteIndex);
          return MaterialApp(
            title: 'Watched',
            debugShowCheckedModeBanner: false,
            themeMode: viewModel.isDarkMode ? ThemeMode.dark : ThemeMode.light,
            themeAnimationDuration: const Duration(milliseconds: 260),
            themeAnimationCurve: Curves.easeOutCubic,
            theme: _buildLightTheme(palette),
            darkTheme: _buildDarkTheme(palette),
            home: const HomeScreen(),
            builder: (context, child) {
              final tema = Theme.of(context);
              final gelap = tema.brightness == Brightness.dark;
              return AnnotatedRegion<SystemUiOverlayStyle>(
                value: SystemUiOverlayStyle(
                  systemNavigationBarColor: tema.scaffoldBackgroundColor,
                  systemNavigationBarContrastEnforced: false,
                  systemNavigationBarIconBrightness:
                      gelap ? Brightness.light : Brightness.dark,
                ),
                child: child!,
              );
            },
          );
        },
      ),
    );
  }
}
