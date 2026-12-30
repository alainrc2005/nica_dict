import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models.dart';

/// Paleta NicaDict (réplica de Color.kt). Los colores de la app se exponen
/// vía [AppPalette] porque varios slots de ColorScheme (background,
/// surfaceVariant…) están deprecados en Flutter; la UI los lee de aquí.
abstract final class AppColors {
  // Dark — "Noche Nica"
  static const Color nicaBg = Color(0xFF0D1A2B);
  static const Color nicaSurface = Color(0xFF15263A);
  static const Color nicaSurfaceVariant = Color(0xFF1D334B);
  static const Color nicaPrimary = Color(0xFF4DD8F7);
  static const Color nicaOnPrimary = Color(0xFF062733);
  static const Color nicaSuccess = Color(0xFF6FE6C8);
  static const Color nicaOnBackground = Color(0xFFE7F0FA);
  static const Color nicaOnSurface = Color(0xFFE1EBF7);
  static const Color nicaOnSurfaceVariant = Color(0xFFA4B8CC);
  static const Color nicaOutline = Color(0xFF34516C);
  static const Color nicaError = Color(0xFFFF8A95);

  // Light — "Brisa"
  static const Color lightBg = Color(0xFFF7F8F4);
  static const Color lightSurface = Color(0xFFF1F4EF);
  static const Color lightSurfaceVariant = Color(0xFFE4ECE8);
  static const Color lightPrimary = Color(0xFF2E7C8F);
  static const Color lightOnPrimary = Color(0xFFFFFFFF);
  static const Color lightSuccess = Color(0xFF4F8A72);
  static const Color lightOnBackground = Color(0xFF1E2A32);
  static const Color lightOnSurface = Color(0xFF22313A);
  static const Color lightOnSurfaceVariant = Color(0xFF5E6E78);
  static const Color lightOutline = Color(0xFFC9D6D6);
  static const Color lightError = Color(0xFFD45D67);
}

/// Colores de la app disponibles en el árbol de widgets.
@immutable
class AppPalette {
  final Color bg;
  final Color surface;
  final Color surfaceVariant;
  final Color primary;
  final Color onPrimary;
  final Color success;
  final Color onBackground;
  final Color onSurface;
  final Color onSurfaceVariant;
  final Color outline;
  final Color error;
  final bool isDark;

  const AppPalette({
    required this.bg,
    required this.surface,
    required this.surfaceVariant,
    required this.primary,
    required this.onPrimary,
    required this.success,
    required this.onBackground,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.outline,
    required this.error,
    required this.isDark,
  });

  static const AppPalette dark = AppPalette(
    bg: AppColors.nicaBg,
    surface: AppColors.nicaSurface,
    surfaceVariant: AppColors.nicaSurfaceVariant,
    primary: AppColors.nicaPrimary,
    onPrimary: AppColors.nicaOnPrimary,
    success: AppColors.nicaSuccess,
    onBackground: AppColors.nicaOnBackground,
    onSurface: AppColors.nicaOnSurface,
    onSurfaceVariant: AppColors.nicaOnSurfaceVariant,
    outline: AppColors.nicaOutline,
    error: AppColors.nicaError,
    isDark: true,
  );

  static const AppPalette light = AppPalette(
    bg: AppColors.lightBg,
    surface: AppColors.lightSurface,
    surfaceVariant: AppColors.lightSurfaceVariant,
    primary: AppColors.lightPrimary,
    onPrimary: AppColors.lightOnPrimary,
    success: AppColors.lightSuccess,
    onBackground: AppColors.lightOnBackground,
    onSurface: AppColors.lightOnSurface,
    onSurfaceVariant: AppColors.lightOnSurfaceVariant,
    outline: AppColors.lightOutline,
    error: AppColors.lightError,
    isDark: false,
  );

  static AppPalette of(BuildContext context) {
    final provider = context.getInheritedWidgetOfExactType<_AppPaletteScope>();
    return provider?.palette ?? (Theme.of(context).brightness == Brightness.dark ? dark : light);
  }
}

class _AppPaletteScope extends InheritedWidget {
  final AppPalette palette;

  const _AppPaletteScope({required this.palette, required super.child});

  @override
  bool updateShouldNotify(_AppPaletteScope oldWidget) => palette != oldWidget.palette;
}

/// Réplica de Theme.kt con acabado editorial/académico: conserva exactamente
/// los 11 colores del esquema original, añade bordes hairline sutiles en
/// tarjetas y tipografía optimizada para lectura de diccionario.
ThemeData buildNicaTheme(bool isDark) {
  final scheme = isDark ? _darkScheme : _lightScheme;
  final palette = isDark ? AppPalette.dark : AppPalette.light;
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: palette.bg,
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: palette.outline.withValues(alpha: isDark ? 0.55 : 0.65),
          width: 1,
        ),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: palette.outline.withValues(alpha: isDark ? 0.4 : 0.55),
      thickness: 1,
      space: 1,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: palette.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: palette.outline.withValues(alpha: 0.7)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: palette.outline.withValues(alpha: 0.7)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: palette.primary, width: 1.5),
      ),
    ),
  );
}

final _lightScheme = ColorScheme.light(
  primary: AppColors.lightPrimary,
  onPrimary: AppColors.lightOnPrimary,
  secondary: AppColors.lightSuccess,
  surface: AppColors.lightSurface,
  onSurface: AppColors.lightOnSurface,
  outline: AppColors.lightOutline,
  error: AppColors.lightError,
);

final _darkScheme = ColorScheme.dark(
  primary: AppColors.nicaPrimary,
  onPrimary: AppColors.nicaOnPrimary,
  secondary: AppColors.nicaSuccess,
  surface: AppColors.nicaSurface,
  onSurface: AppColors.nicaOnSurface,
  outline: AppColors.nicaOutline,
  error: AppColors.nicaError,
);

/// Widget raíz de tema: resuelve AppThemeMode.SYSTEM con el brillo del
/// sistema, provee [AppPalette] al árbol y aplica el estilo de barras.
class NicaDictTheme extends StatelessWidget {
  final AppThemeMode themeMode;
  final Widget child;

  const NicaDictTheme({required this.themeMode, required this.child, super.key});

  static bool resolveIsDark(AppThemeMode mode, Brightness platform) {
    return switch (mode) {
      AppThemeMode.system => platform == Brightness.dark,
      AppThemeMode.light => false,
      AppThemeMode.dark => true,
    };
  }

  @override
  Widget build(BuildContext context) {
    final platform =
        MediaQuery.maybeOf(context)?.platformBrightness ?? Brightness.light;
    final isDark = resolveIsDark(themeMode, platform);
    final palette = isDark ? AppPalette.dark : AppPalette.light;
    return _AppPaletteScope(
      palette: palette,
      child: _SystemBarsApplier(palette: palette, child: child),
    );
  }
}

/// Aplica el estilo de barras del sistema después del frame (statusBarColor=
/// background, navigationBarColor=surface, iconos claros en modo oscuro),
/// replicando el SideEffect de Theme.kt.
class _SystemBarsApplier extends StatefulWidget {
  final AppPalette palette;
  final Widget child;

  const _SystemBarsApplier({required this.palette, required this.child});

  @override
  State<_SystemBarsApplier> createState() => _SystemBarsApplierState();
}

class _SystemBarsApplierState extends State<_SystemBarsApplier> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _apply();
  }

  @override
  void didUpdateWidget(covariant _SystemBarsApplier oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.palette != widget.palette) _apply();
  }

  void _apply() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) SystemChromeOverlay.apply(widget.palette);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Aplica el estilo de barras del sistema.
abstract final class SystemChromeOverlay {
  static void apply(AppPalette palette) {
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: palette.bg,
        systemNavigationBarColor: palette.surface,
        statusBarBrightness: palette.isDark ? Brightness.dark : Brightness.light,
        statusBarIconBrightness: palette.isDark ? Brightness.light : Brightness.dark,
        systemNavigationBarIconBrightness:
            palette.isDark ? Brightness.light : Brightness.dark,
      ),
    );
  }
}
