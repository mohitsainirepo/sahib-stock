import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

enum AccentPreset {
  royalBlue('Royal Blue', Color(0xFF2563EB), Color(0xFF60A5FA)),
  deepCobalt('Deep Cobalt', Color(0xFF1D4ED8), Color(0xFF60A5FA)),
  oceanTeal('Ocean Teal', Color(0xFF0F766E), Color(0xFF2DD4BF)),
  indigo('Indigo Slate', Color(0xFF4F46E5), Color(0xFF818CF8));

  const AccentPreset(this.label, this.lightPrimary, this.darkPrimary);
  final String label;
  final Color lightPrimary;
  final Color darkPrimary;
}

enum AppTextScale {
  compact('Compact', 0.92),
  normal('Default', 1.0),
  large('Large', 1.12);

  const AppTextScale(this.label, this.factor);
  final String label;
  final double factor;
}

@immutable
class SahibPalette extends ThemeExtension<SahibPalette> {
  const SahibPalette({
    required this.isDark,
    required this.background,
    required this.surface,
    required this.surfaceSubtle,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.primary,
    required this.primarySoft,
    required this.onPrimary,
    required this.rawMaterial,
    required this.rawMaterialSoft,
    required this.bulk,
    required this.bulkSoft,
    required this.onBulk,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.danger,
    required this.dangerSoft,
  });

  final bool isDark;
  final Color background;
  final Color surface;
  final Color surfaceSubtle;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color primary;
  final Color primarySoft;
  final Color onPrimary;
  final Color rawMaterial;
  final Color rawMaterialSoft;
  final Color bulk;
  final Color bulkSoft;
  final Color onBulk;
  final Color success;
  final Color successSoft;
  final Color warning;
  final Color warningSoft;
  final Color danger;
  final Color dangerSoft;

  static SahibPalette light(AccentPreset accent) {
    final p = accent.lightPrimary;
    return SahibPalette(
      isDark: false,
      background: const Color(0xFFF4F6FA),
      surface: const Color(0xFFFFFFFF),
      surfaceSubtle: const Color(0xFFEEF2F7),
      border: const Color(0xFFDDE5EF),
      textPrimary: const Color(0xFF0F172A),
      textSecondary: const Color(0xFF475569),
      textMuted: const Color(0xFF64748B),
      primary: p,
      primarySoft: p.withValues(alpha: 0.11),
      onPrimary: Colors.white,
      rawMaterial: p,
      rawMaterialSoft: p.withValues(alpha: 0.11),
      bulk: const Color(0xFF0F766E),
      bulkSoft: const Color(0xFFE3F4F1),
      onBulk: Colors.white,
      success: const Color(0xFF15803D),
      successSoft: const Color(0xFFDCFCE7),
      warning: const Color(0xFFB45309),
      warningSoft: const Color(0xFFFEF3C7),
      danger: const Color(0xFFB91C1C),
      dangerSoft: const Color(0xFFFEE2E2),
    );
  }

  static SahibPalette dark(AccentPreset accent) {
    final p = accent.darkPrimary;
    return SahibPalette(
      isDark: true,
      background: const Color(0xFF0B1120),
      surface: const Color(0xFF131C2E),
      surfaceSubtle: const Color(0xFF1B2740),
      border: const Color(0xFF283856),
      textPrimary: const Color(0xFFF1F5F9),
      textSecondary: const Color(0xFFBCC9DC),
      textMuted: const Color(0xFF93A6C4),
      primary: p,
      primarySoft: p.withValues(alpha: 0.20),
      onPrimary: const Color(0xFF061326),
      rawMaterial: p,
      rawMaterialSoft: p.withValues(alpha: 0.20),
      bulk: const Color(0xFF2DD4BF),
      bulkSoft: const Color(0xFF0F3532),
      onBulk: const Color(0xFF042220),
      success: const Color(0xFF4ADE80),
      successSoft: const Color(0xFF113524),
      warning: const Color(0xFFFBBF24),
      warningSoft: const Color(0xFF3A2A10),
      danger: const Color(0xFFF87171),
      dangerSoft: const Color(0xFF3B1A1F),
    );
  }

  @override
  SahibPalette copyWith({
    bool? isDark,
    Color? background,
    Color? surface,
    Color? surfaceSubtle,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? primary,
    Color? primarySoft,
    Color? onPrimary,
    Color? rawMaterial,
    Color? rawMaterialSoft,
    Color? bulk,
    Color? bulkSoft,
    Color? onBulk,
    Color? success,
    Color? successSoft,
    Color? warning,
    Color? warningSoft,
    Color? danger,
    Color? dangerSoft,
  }) {
    return SahibPalette(
      isDark: isDark ?? this.isDark,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      primary: primary ?? this.primary,
      primarySoft: primarySoft ?? this.primarySoft,
      onPrimary: onPrimary ?? this.onPrimary,
      rawMaterial: rawMaterial ?? this.rawMaterial,
      rawMaterialSoft: rawMaterialSoft ?? this.rawMaterialSoft,
      bulk: bulk ?? this.bulk,
      bulkSoft: bulkSoft ?? this.bulkSoft,
      onBulk: onBulk ?? this.onBulk,
      success: success ?? this.success,
      successSoft: successSoft ?? this.successSoft,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      danger: danger ?? this.danger,
      dangerSoft: dangerSoft ?? this.dangerSoft,
    );
  }

  @override
  SahibPalette lerp(covariant ThemeExtension<SahibPalette>? other, double t) {
    if (other is! SahibPalette) return this;
    return SahibPalette(
      isDark: t < 0.5 ? isDark : other.isDark,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      rawMaterial: Color.lerp(rawMaterial, other.rawMaterial, t)!,
      rawMaterialSoft: Color.lerp(rawMaterialSoft, other.rawMaterialSoft, t)!,
      bulk: Color.lerp(bulk, other.bulk, t)!,
      bulkSoft: Color.lerp(bulkSoft, other.bulkSoft, t)!,
      onBulk: Color.lerp(onBulk, other.onBulk, t)!,
      success: Color.lerp(success, other.success, t)!,
      successSoft: Color.lerp(successSoft, other.successSoft, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerSoft: Color.lerp(dangerSoft, other.dangerSoft, t)!,
    );
  }
}

extension SahibPaletteContext on BuildContext {
  SahibPalette get palette =>
      Theme.of(this).extension<SahibPalette>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? SahibPalette.dark(AccentPreset.royalBlue)
          : SahibPalette.light(AccentPreset.royalBlue));
}

class SahibTheme {
  SahibTheme._();

  static ThemeData buildLight(AccentPreset accent) =>
      _build(SahibPalette.light(accent), Brightness.light);

  static ThemeData buildDark(AccentPreset accent) =>
      _build(SahibPalette.dark(accent), Brightness.dark);

  static ThemeData _build(SahibPalette pal, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final overlayStyle = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: pal.surface,
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
    );

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: pal.primary,
      onPrimary: pal.onPrimary,
      primaryContainer: pal.primarySoft,
      onPrimaryContainer: pal.primary,
      secondary: pal.bulk,
      onSecondary: pal.onBulk,
      secondaryContainer: pal.bulkSoft,
      onSecondaryContainer: pal.bulk,
      error: pal.danger,
      onError: isDark ? const Color(0xFF2B0B0E) : Colors.white,
      errorContainer: pal.dangerSoft,
      onErrorContainer: pal.danger,
      surface: pal.surface,
      onSurface: pal.textPrimary,
      onSurfaceVariant: pal.textSecondary,
      outline: pal.border,
      outlineVariant: pal.border,
      surfaceContainerHighest: pal.surfaceSubtle,
    );

    final baseText = TextTheme(
      headlineSmall: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w800,
        color: pal.textPrimary,
        letterSpacing: -0.4,
      ),
      titleLarge: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: pal.textPrimary,
        letterSpacing: -0.25,
      ),
      titleMedium: TextStyle(
        fontSize: 15.5,
        fontWeight: FontWeight.w700,
        color: pal.textPrimary,
      ),
      titleSmall: TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
        color: pal.textPrimary,
      ),
      bodyLarge: TextStyle(fontSize: 15, color: pal.textPrimary),
      bodyMedium: TextStyle(fontSize: 13.5, color: pal.textPrimary),
      bodySmall: TextStyle(fontSize: 12, color: pal.textSecondary),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: pal.textPrimary,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: pal.textSecondary,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: pal.textMuted,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: pal.background,
      textTheme: baseText,
      extensions: [pal],
      appBarTheme: AppBarTheme(
        backgroundColor: pal.surface,
        foregroundColor: pal.textPrimary,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: overlayStyle,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 16,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: pal.textPrimary,
          letterSpacing: -0.3,
        ),
        iconTheme: IconThemeData(color: pal.textPrimary),
        shape: Border(bottom: BorderSide(color: pal.border)),
      ),
      cardTheme: CardThemeData(
        color: pal.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: pal.border),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: pal.surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: pal.textPrimary,
        ),
        contentTextStyle: TextStyle(
          fontSize: 13.5,
          color: pal.textSecondary,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: pal.border),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: pal.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: pal.surface,
        dragHandleColor: pal.border,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: pal.surfaceSubtle,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        hintStyle: TextStyle(color: pal.textMuted, fontSize: 13.5),
        labelStyle: TextStyle(color: pal.textSecondary, fontSize: 13.5),
        floatingLabelStyle:
            TextStyle(color: pal.primary, fontWeight: FontWeight.w600),
        prefixIconColor: pal.textSecondary,
        suffixIconColor: pal.textSecondary,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: pal.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: pal.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: pal.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: pal.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: pal.danger, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: pal.primary,
          foregroundColor: pal.onPrimary,
          minimumSize: const Size(0, 46),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: pal.textPrimary,
          minimumSize: const Size(0, 44),
          side: BorderSide(color: pal.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: pal.primary,
          textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
        ),
      ),
      chipTheme: ChipThemeData(
        color: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return pal.primarySoft;
          return pal.surface;
        }),
        backgroundColor: pal.surface,
        selectedColor: pal.primarySoft,
        side: BorderSide(color: pal.border),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        labelStyle: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: pal.textPrimary,
        ),
        secondaryLabelStyle: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: pal.primary,
        ),
        iconTheme: IconThemeData(color: pal.textSecondary, size: 16),
        checkmarkColor: pal.primary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return pal.primarySoft;
            return pal.surface;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return pal.primary;
            return pal.textSecondary;
          }),
          side: WidgetStatePropertyAll(BorderSide(color: pal.border)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: pal.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: pal.primarySoft,
        height: 64,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? pal.primary : pal.textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: isSelected ? pal.primary : pal.textSecondary,
            size: 22,
          );
        }),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return pal.onPrimary;
          return pal.textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return pal.primary;
          return pal.surfaceSubtle;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return pal.primary;
          return pal.border;
        }),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: pal.textSecondary,
        textColor: pal.textPrimary,
      ),
      dividerTheme: DividerThemeData(
        color: pal.border,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        elevation: 2,
        backgroundColor: pal.primary,
        foregroundColor: pal.onPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
