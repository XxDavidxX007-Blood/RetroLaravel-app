import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Identidad visual de Retro Restaurant (la misma de la web):
/// dorado #C5A059 sobre negro, títulos en Playfair Display y texto en Montserrat.
class RetroColors {
  static const gold = Color(0xFFC5A059);
  static const goldLight = Color(0xFFD4B773);
  static const goldDark = Color(0xFF9C7C3C);
  static const negro = Color(0xFF0A0A0A);
  static const carbon = Color(0xFF1A1A1A);
  static const vino = Color(0xFF7A1F2B);

  static const gradienteOro = LinearGradient(
    colors: [Color(0xFFE3C78A), gold, goldDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const gradienteNoche = LinearGradient(
    colors: [Color(0xFF2A2418), negro],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}

class RetroTheme {
  static ThemeData _base(Brightness brillo) {
    final oscuro = brillo == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: RetroColors.gold,
      brightness: brillo,
      primary: oscuro ? RetroColors.gold : RetroColors.goldDark,
      secondary: RetroColors.vino,
      surface: oscuro ? RetroColors.negro : const Color(0xFFFAF7F0),
    ).copyWith(
      surfaceContainerLowest: oscuro ? const Color(0xFF070707) : Colors.white,
      surfaceContainerLow: oscuro ? const Color(0xFF121212) : const Color(0xFFF7F2E6),
      surfaceContainer: oscuro ? RetroColors.carbon : const Color(0xFFF2EBDA),
      surfaceContainerHigh: oscuro ? const Color(0xFF222018) : const Color(0xFFEDE3CC),
      onPrimary: RetroColors.negro,
    );

    final texto = GoogleFonts.montserratTextTheme(ThemeData(brightness: brillo).textTheme);
    final titulos = GoogleFonts.playfairDisplayTextTheme(texto);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      textTheme: texto.copyWith(
        displayLarge: titulos.displayLarge,
        displayMedium: titulos.displayMedium,
        displaySmall: titulos.displaySmall,
        headlineLarge: titulos.headlineLarge,
        headlineMedium: titulos.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
        headlineSmall: titulos.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        titleLarge: titulos.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: GoogleFonts.playfairDisplay(fontSize: 22, fontWeight: FontWeight.w700, color: scheme.onSurface),
      ),
      cardTheme: CardThemeData(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        color: scheme.surfaceContainer,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: RetroColors.gold.withValues(alpha: oscuro ? 0.18 : 0.25)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: RetroColors.gold.withValues(alpha: 0.25)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: RetroColors.gold, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: RetroColors.gold,
          foregroundColor: RetroColors.negro,
          textStyle: GoogleFonts.montserrat(fontWeight: FontWeight.w700, letterSpacing: 0.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: RetroColors.gold),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        selectedColor: RetroColors.gold,
        checkmarkColor: RetroColors.negro,
        secondaryLabelStyle: const TextStyle(color: RetroColors.negro, fontWeight: FontWeight.w600),
        side: BorderSide(color: RetroColors.gold.withValues(alpha: 0.35)),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: RetroColors.gold,
        foregroundColor: RetroColors.negro,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: oscuro ? const Color(0xFF0F0F0F) : Colors.white,
        indicatorColor: RetroColors.gold.withValues(alpha: 0.22),
        labelTextStyle: WidgetStatePropertyAll(GoogleFonts.montserrat(fontSize: 12, fontWeight: FontWeight.w600)),
      ),
      navigationDrawerTheme: NavigationDrawerThemeData(
        backgroundColor: oscuro ? const Color(0xFF0F0F0F) : Colors.white,
        indicatorColor: RetroColors.gold.withValues(alpha: 0.22),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: RetroColors.carbon,
        contentTextStyle: GoogleFonts.montserrat(color: RetroColors.goldLight, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: RetroColors.gold.withValues(alpha: 0.4)),
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
      }),
      dividerTheme: DividerThemeData(color: RetroColors.gold.withValues(alpha: 0.15)),
    );
  }

  static final ThemeData oscuro = _base(Brightness.dark);
  static final ThemeData claro = _base(Brightness.light);
}
