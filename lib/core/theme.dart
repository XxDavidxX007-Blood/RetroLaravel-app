import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Identidad visual de Retro Restaurant.
/// Se conservan los nombres públicos usados por el resto de la aplicación.
class RetroColors {
  static const gold = Color(0xFFC5A059);
  static const goldLight = Color(0xFFDCC48F);
  static const goldDark = Color(0xFF9C7C3C);

  static const negro = Color(0xFF090909);
  static const carbon = Color(0xFF171717);
  static const carbonLight = Color(0xFF202020);
  static const vino = Color(0xFF7A1F2B);
  static const marfil = Color(0xFFF3EFE7);

  static const line = Color(0xFF39332A);
  static const muted = Color(0xFFAAA39A);

  static const gradienteOro = LinearGradient(
    colors: [Color(0xFFE7D09A), gold, goldDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const gradienteNoche = LinearGradient(
    colors: [Color(0xFF252018), negro],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const gradienteTarjeta = LinearGradient(
    colors: [Color(0xFF222018), Color(0xFF151515)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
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
      surface: oscuro ? RetroColors.negro : const Color(0xFFFAF8F3),
    ).copyWith(
      surfaceContainerLowest:
          oscuro ? const Color(0xFF080808) : Colors.white,
      surfaceContainerLow:
          oscuro ? const Color(0xFF111111) : const Color(0xFFF7F3EA),
      surfaceContainer:
          oscuro ? RetroColors.carbon : const Color(0xFFF0EBDD),
      surfaceContainerHigh:
          oscuro ? RetroColors.carbonLight : const Color(0xFFE9E1D1),
      onPrimary: RetroColors.negro,
      onSurface: oscuro ? const Color(0xFFF2EEE7) : const Color(0xFF24211D),
      outline: oscuro ? const Color(0xFF625A4D) : const Color(0xFFBEB5A5),
    );

    final textoBase =
        GoogleFonts.montserratTextTheme(ThemeData(brightness: brillo).textTheme);
    final titulos = GoogleFonts.playfairDisplayTextTheme(textoBase);

    final colorBorde = RetroColors.gold.withValues(
      alpha: oscuro ? 0.16 : 0.25,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brillo,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      visualDensity: VisualDensity.adaptivePlatformDensity,

      textTheme: textoBase.copyWith(
        displayLarge: titulos.displayLarge?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -1.2,
        ),
        displayMedium: titulos.displayMedium?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.8,
        ),
        displaySmall: titulos.displaySmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        headlineLarge: titulos.headlineLarge?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        headlineMedium: titulos.headlineMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        headlineSmall: titulos.headlineSmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        titleLarge: titulos.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        titleMedium: textoBase.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        titleSmall: textoBase.titleSmall?.copyWith(
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: textoBase.bodyLarge?.copyWith(height: 1.5),
        bodyMedium: textoBase.bodyMedium?.copyWith(height: 1.45),
        bodySmall: textoBase.bodySmall?.copyWith(height: 1.4),
        labelLarge: textoBase.labelLarge?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),

      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        toolbarHeight: 64,
        titleTextStyle: GoogleFonts.playfairDisplay(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
        iconTheme: IconThemeData(
          color: oscuro ? RetroColors.goldLight : RetroColors.goldDark,
        ),
      ),

      cardTheme: CardThemeData(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        color: scheme.surfaceContainer,
        elevation: 0,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: colorBorde, width: 0.8),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        hintStyle: TextStyle(
          color: scheme.onSurface.withValues(alpha: 0.48),
          fontSize: 13,
        ),
        labelStyle: TextStyle(
          color: scheme.onSurface.withValues(alpha: 0.72),
          fontSize: 13,
        ),
        prefixIconColor: RetroColors.goldLight,
        suffixIconColor: scheme.onSurface.withValues(alpha: 0.65),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: colorBorde),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(
            color: RetroColors.gold,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(
            color: scheme.error.withValues(alpha: 0.8),
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: scheme.error, width: 1.5),
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: RetroColors.gold,
          foregroundColor: RetroColors.negro,
          disabledBackgroundColor: RetroColors.gold.withValues(alpha: 0.28),
          disabledForegroundColor: RetroColors.negro.withValues(alpha: 0.5),
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          textStyle: GoogleFonts.montserrat(
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          minimumSize: const Size(0, 46),
          side: BorderSide(color: RetroColors.gold.withValues(alpha: 0.65)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: GoogleFonts.montserrat(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: oscuro ? RetroColors.goldLight : RetroColors.goldDark,
          textStyle: GoogleFonts.montserrat(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        selectedColor: RetroColors.gold.withValues(alpha: 0.20),
        disabledColor: scheme.surfaceContainerLow,
        checkmarkColor: RetroColors.goldLight,
        labelStyle: GoogleFonts.montserrat(
          color: scheme.onSurface,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: GoogleFonts.montserrat(
          color: RetroColors.negro,
          fontWeight: FontWeight.w700,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(30),
        ),
        side: BorderSide(color: colorBorde),
      ),

      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: RetroColors.gold,
        foregroundColor: RetroColors.negro,
        elevation: 3,
      ),

      navigationBarTheme: NavigationBarThemeData(
        backgroundColor:
            oscuro ? const Color(0xFF101010) : Colors.white,
        indicatorColor: RetroColors.gold.withValues(alpha: 0.20),
        elevation: 0,
        labelTextStyle: WidgetStatePropertyAll(
          GoogleFonts.montserrat(
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          return IconThemeData(
            color: states.contains(WidgetState.selected)
                ? RetroColors.goldLight
                : scheme.onSurface.withValues(alpha: 0.68),
          );
        }),
      ),

      navigationDrawerTheme: NavigationDrawerThemeData(
        backgroundColor:
            oscuro ? const Color(0xFF101010) : Colors.white,
        indicatorColor: RetroColors.gold.withValues(alpha: 0.18),
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF24211D),
        contentTextStyle: GoogleFonts.montserrat(
          color: RetroColors.marfil,
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: RetroColors.gold.withValues(alpha: 0.30),
          ),
        ),
      ),

      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: RetroColors.gold,
        linearTrackColor: RetroColors.gold.withValues(alpha: 0.13),
        circularTrackColor: RetroColors.gold.withValues(alpha: 0.13),
      ),

      dividerTheme: DividerThemeData(
        color: RetroColors.gold.withValues(alpha: 0.13),
        thickness: 0.7,
        space: 1,
      ),

      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
        },
      ),
    );
  }

  static final ThemeData oscuro = _base(Brightness.dark);
  static final ThemeData claro = _base(Brightness.light);
}
