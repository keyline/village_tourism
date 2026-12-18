import 'package:flutter/material.dart';

import 'accessible_page_transitions.dart';

abstract final class AppColors {
  static const background = Color(0xFFFEF3E4);
  static const panel = Color(0xFFFFF9EF);
  static const forest = Color(0xFF163115);
  static const brown = Color(0xFF623411);
  static const ink = Color(0xFF243A2B);
  static const muted = Color(0xFF726E5B);
  static const line = Color(0xFFE0CFAD);
  static const sage = Color(0xFFE8EACF);
  static const terracotta = Color(0xFF952B0D);
  static const gold = Color(0xFFC79643);
  static const lotus = Color(0xFFF6E2B6);
  static const ochre = Color(0xFF906619);
  static const imageTagBackground = Color.fromRGBO(0, 0, 0, .56756);
  static const imageTagText = Color(0xFFEBDEC7);

  static Color forTheme(BuildContext context, Color color) {
    if (Theme.of(context).colorScheme.primary != JharkhandColors.primary) {
      return color;
    }
    return switch (color) {
      forest || brown || terracotta => JharkhandColors.primary,
      ink => Colors.black,
      muted => JharkhandColors.muted,
      sage || lotus => JharkhandColors.highlight,
      panel => Colors.white,
      line => JharkhandColors.primary.withValues(alpha: .35),
      gold || ochre => JharkhandColors.gold,
      _ => color,
    };
  }
}

abstract final class JharkhandColors {
  static const primary = Color(0xFF92411A);
  static const background = Color(0xFFFCF4E7);
  static const highlight = Color(0xFFFFF0CC);
  static const gold = Color(0xFFBF760C);
  static const olive = Color(0xFF544B0F);
  static const muted = Color(0xFF707070);
}

abstract final class AppTheme {
  static const jharkhandHeaderHeight = 80.0;
  static const jharkhandHeaderArtworkHeight = 68.0;
  static const jharkhandHeaderArtworkGap = 6.0;
  static const odishaHeaderArtworkWidth = 112.0;
  static const odishaHeaderArtworkHeight = 74.0;
  static const headerBorderHeight = 5.1;
  static const fontFamily = 'Manrope';
  static const headingFontFamily = 'Lora';
  static const jharkhandFontFamily = 'IBM Plex Serif';

  static ThemeData get light => lightFor(AppColors.forest);

  static ThemeData lightFor(
    Color primary, {
    Color background = AppColors.background,
  }) {
    final isJharkhand = primary == JharkhandColors.primary;
    final bodyFont = isJharkhand ? jharkhandFontFamily : fontFamily;
    final headingFont = isJharkhand ? jharkhandFontFamily : headingFontFamily;
    final ink = isJharkhand ? Colors.black : AppColors.ink;
    final muted = isJharkhand ? JharkhandColors.muted : AppColors.muted;
    final line = isJharkhand ? primary.withValues(alpha: .35) : AppColors.line;
    final panel = isJharkhand
        ? Colors.white
        : Color.alphaBlend(primary.withValues(alpha: .025), background);
    final fieldRadius = isJharkhand ? 6.0 : 14.0;
    final actionButtonStyle = isJharkhand
        ? FilledButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: Colors.white,
          ).copyWith(
            side: WidgetStateProperty.resolveWith(
              (states) => BorderSide(
                color: states.contains(WidgetState.disabled)
                    ? primary.withValues(alpha: .38)
                    : primary,
              ),
            ),
          )
        : null;
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      primary: primary,
      primaryContainer: isJharkhand ? JharkhandColors.highlight : null,
      onPrimaryContainer: isJharkhand ? primary : null,
      secondary: isJharkhand ? JharkhandColors.gold : AppColors.terracotta,
      secondaryContainer: isJharkhand ? JharkhandColors.highlight : null,
      onSecondaryContainer: isJharkhand ? primary : null,
      tertiary: isJharkhand ? JharkhandColors.olive : AppColors.ochre,
      tertiaryContainer: isJharkhand ? JharkhandColors.highlight : null,
      onTertiaryContainer: isJharkhand ? JharkhandColors.olive : null,
      surface: background,
      onSurface: ink,
      onSurfaceVariant: muted,
      outline: line,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: bodyFont,
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          for (final platform in TargetPlatform.values)
            platform: const AccessiblePageTransitions(),
        },
      ),
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      iconTheme: isJharkhand ? IconThemeData(color: primary) : null,
      iconButtonTheme: IconButtonThemeData(
        style: isJharkhand
            ? IconButton.styleFrom(foregroundColor: primary)
            : null,
      ),
      textTheme: TextTheme(
        headlineMedium: TextStyle(
          fontFamily: headingFont,
          fontSize: 26,
          fontWeight: isJharkhand ? FontWeight.w500 : FontWeight.w700,
          height: 1.18,
          letterSpacing: -0.8,
        ),
        titleLarge: TextStyle(
          fontFamily: headingFont,
          fontSize: isJharkhand ? 22 : 19,
          fontWeight: isJharkhand ? FontWeight.w500 : FontWeight.w700,
          letterSpacing: -0.4,
        ),
        titleMedium: TextStyle(
          fontFamily: headingFont,
          fontSize: 16,
          fontWeight: isJharkhand ? FontWeight.w500 : FontWeight.w700,
          letterSpacing: -0.3,
        ),
        titleSmall: TextStyle(
          fontFamily: headingFont,
          fontSize: 13,
          fontWeight: isJharkhand ? FontWeight.w500 : FontWeight.w700,
          height: 1.35,
        ),
        bodyLarge: TextStyle(fontSize: 13, height: 1.55),
        bodyMedium: TextStyle(fontSize: 12, height: 1.5),
        bodySmall: TextStyle(fontSize: 11, height: 1.45, color: muted),
        labelLarge: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        labelMedium: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        labelSmall: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
        ),
      ).apply(bodyColor: ink, displayColor: ink),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        hintStyle: TextStyle(fontSize: 12, color: muted),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(fieldRadius),
          borderSide: BorderSide(color: primary),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(fieldRadius),
          borderSide: BorderSide(color: primary),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(fieldRadius),
          borderSide: BorderSide(color: primary),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(fieldRadius),
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(isJharkhand ? 6 : 12),
          ),
        ).merge(actionButtonStyle),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(style: actionButtonStyle),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: background,
        indicatorColor: primary,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? isJharkhand
                      ? Colors.white
                      : AppColors.panel
                : primary,
          ),
        ),
        elevation: 0,
        height: 52,
        labelPadding: const EdgeInsets.only(top: 2),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: headingFont,
            fontSize: 10,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected) ? primary : muted,
          ),
        ),
      ),
      appBarTheme: AppBarTheme(
        toolbarHeight: isJharkhand
            ? jharkhandHeaderHeight + headerBorderHeight
            : null,
        centerTitle: isJharkhand ? false : null,
        leadingWidth: isJharkhand ? 48 : null,
        titleSpacing: isJharkhand ? 8 : null,
        titleTextStyle: isJharkhand
            ? TextStyle(
                fontFamily: jharkhandFontFamily,
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: primary,
              )
            : null,
        backgroundColor: isJharkhand ? Colors.white : background,
        foregroundColor: primary,
        surfaceTintColor: Colors.transparent,
        elevation: 3,
        scrolledUnderElevation: 3,
        shadowColor: isJharkhand
            ? primary.withValues(alpha: .2)
            : const Color(0x40623411),
      ),
      cardTheme: CardThemeData(color: panel, elevation: 0),
      dialogTheme: DialogThemeData(backgroundColor: background),
      popupMenuTheme: PopupMenuThemeData(
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        textStyle: TextStyle(
          fontFamily: bodyFont,
          fontSize: 13,
          fontWeight: FontWeight.w500,
          height: 1.3,
          color: ink,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: background,
        showDragHandle: true,
      ),
      dividerColor: line,
      dividerTheme: DividerThemeData(color: line, thickness: 1),
    );
  }
}
