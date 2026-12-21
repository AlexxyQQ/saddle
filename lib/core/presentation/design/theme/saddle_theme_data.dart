import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../motion/saddle_page_transitions.dart';
import '../tokens/tokens.dart';

abstract final class SaddleThemeData {
  static ThemeData build({required Brightness brightness}) {
    final isDark = brightness == Brightness.dark;
    final c = isDark ? SaddleColors.dark : SaddleColors.light;
    final m = isDark ? SaddleMaterials.dark : SaddleMaterials.light;
    final t = SaddleType.standard;

    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.accent,
      onPrimary: c.onAccent,
      primaryContainer: Color.alphaBlend(c.accentSoft, c.surface),
      onPrimaryContainer: c.accent,
      secondary: c.warning,
      onSecondary: c.onWarning,
      secondaryContainer: Color.alphaBlend(c.warningSoft, c.surface),
      onSecondaryContainer: c.warning,
      tertiary: c.success,
      onTertiary: c.onSuccess,
      tertiaryContainer: Color.alphaBlend(c.successSoft, c.surface),
      onTertiaryContainer: c.success,
      error: c.danger,
      onError: c.onDanger,
      errorContainer: Color.alphaBlend(c.dangerSoft, c.surface),
      onErrorContainer: c.danger,
      surface: c.canvas,
      onSurface: c.ink,
      onSurfaceVariant: c.inkSecondary,
      surfaceDim: c.canvas,
      surfaceBright: c.surfaceRaised,
      surfaceContainerLowest: c.surfaceSunken,
      surfaceContainerLow: c.surface,
      surfaceContainer: c.surface,
      surfaceContainerHigh: c.surfaceRaised,
      surfaceContainerHighest: c.surfaceRaised,
      outline: c.strokeStrong,
      outlineVariant: c.stroke,
      shadow: Colors.black,
      scrim: c.scrim,
      inverseSurface: c.ink,
      onInverseSurface: c.canvas,
      inversePrimary: c.accent,
      surfaceTint: Colors.transparent,
    );

    WidgetStateProperty<Color?> overlay(Color base) =>
        WidgetStateProperty.resolveWith((s) {
          if (s.contains(WidgetState.pressed)) {
            return base.withValues(alpha: 0.14);
          }
          if (s.contains(WidgetState.focused)) {
            return base.withValues(alpha: 0.12);
          }
          if (s.contains(WidgetState.hovered)) {
            return base.withValues(alpha: 0.06);
          }
          return null;
        });

    final pill = SaddleRadii.pillShape();
    const minSize = Size(
      SaddleSpacing.minTouchTarget,
      SaddleSpacing.minTouchTarget,
    );
    final buttonText = t.bodyStrong;

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: SaddleType.sansFamily,
    );

    final textTheme = base.textTheme
        .copyWith(
          displayLarge: t.displayXL,
          displayMedium: t.display,
          displaySmall: t.title1,
          headlineLarge: t.title1,
          headlineMedium: t.title2,
          headlineSmall: t.headline,
          titleLarge: t.title2,
          titleMedium: t.headline,
          titleSmall: t.bodyStrong,
          bodyLarge: t.body,
          bodyMedium: t.callout,
          bodySmall: t.footnote,
          labelLarge: t.bodyStrong,
          labelMedium: t.caption,
          labelSmall: t.overline,
        )
        .apply(
          fontFamily: SaddleType.sansFamily,
          bodyColor: c.ink,
          displayColor: c.ink,
        );

    final cardShape = SaddleRadii.shape(
      SaddleRadii.lg,
      side: BorderSide(color: c.stroke),
    );

    return base.copyWith(
      scaffoldBackgroundColor: c.canvas,
      canvasColor: c.canvas,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: c.ink.withValues(alpha: 0.08),
      hoverColor: c.ink.withValues(alpha: 0.05),
      dividerColor: c.stroke,
      disabledColor: c.inkTertiary,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: SaddlePageTransitionsBuilder(),
          TargetPlatform.iOS: SaddlePageTransitionsBuilder(),
          TargetPlatform.fuchsia: SaddlePageTransitionsBuilder(),
          TargetPlatform.linux: SaddlePageTransitionsBuilder(),
          TargetPlatform.macOS: SaddlePageTransitionsBuilder(),
          TargetPlatform.windows: SaddlePageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.canvas,
        foregroundColor: c.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: t.headline.copyWith(color: c.ink),
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          padding: SaddleSpacing.buttonInsets,
          shape: pill,
          textStyle: buttonText,
          backgroundColor: c.accent,
          foregroundColor: c.onAccent,
          disabledBackgroundColor: c.surfaceSunken,
          disabledForegroundColor: c.inkTertiary,
        ).copyWith(overlayColor: overlay(c.onAccent)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(64, 52),
          padding: SaddleSpacing.buttonInsets,
          shape: pill,
          textStyle: buttonText,
          elevation: 0,
          backgroundColor: c.surfaceRaised,
          foregroundColor: c.ink,
        ).copyWith(overlayColor: overlay(c.ink)),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 52),
          padding: SaddleSpacing.buttonInsets,
          shape: pill,
          textStyle: buttonText,
          foregroundColor: c.ink,
          side: BorderSide(color: c.strokeStrong),
        ).copyWith(overlayColor: overlay(c.ink)),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: minSize,
          padding: const EdgeInsets.symmetric(horizontal: SaddleSpacing.lg),
          shape: pill,
          textStyle: buttonText,
          foregroundColor: c.accent,
        ).copyWith(overlayColor: overlay(c.accent)),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: minSize,
          foregroundColor: c.ink,
        ).copyWith(overlayColor: overlay(c.ink)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: c.accent,
        foregroundColor: c.onAccent,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: SaddleRadii.shape(SaddleRadii.lg),
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.black,
        shape: cardShape,
        clipBehavior: Clip.antiAlias,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        backgroundColor: c.glassFill,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        indicatorColor: c.accentSoft,
        indicatorShape: pill,
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            size: 24,
            color: s.contains(WidgetState.selected) ? c.accent : c.inkSecondary,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => t.caption.copyWith(
            color: s.contains(WidgetState.selected) ? c.accent : c.inkSecondary,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: c.surface,
        indicatorColor: c.accentSoft,
        indicatorShape: pill,
        selectedIconTheme: IconThemeData(color: c.accent),
        unselectedIconTheme: IconThemeData(color: c.inkSecondary),
        selectedLabelTextStyle: t.caption.copyWith(color: c.accent),
        unselectedLabelTextStyle: t.caption.copyWith(color: c.inkSecondary),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surfaceSunken,
        selectedColor: c.accentSoft,
        disabledColor: c.surfaceSunken,
        side: BorderSide(color: c.stroke),
        shape: pill,
        labelStyle: t.callout.copyWith(color: c.ink),
        secondaryLabelStyle: t.callout.copyWith(color: c.accent),
        padding: SaddleSpacing.chipInsets,
        showCheckmark: false,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
          shape: WidgetStatePropertyAll(pill),
          textStyle: WidgetStatePropertyAll(t.callout),
          side: WidgetStatePropertyAll(BorderSide(color: c.strokeStrong)),
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? c.accentSoft
                : Colors.transparent,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? c.accent : c.ink,
          ),
          overlayColor: overlay(c.ink),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.onAccent : c.ink,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.accent : c.surfaceSunken,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? Colors.transparent
              : c.strokeStrong,
        ),
        overlayColor: overlay(c.accent),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) =>
              s.contains(WidgetState.selected) ? c.accent : Colors.transparent,
        ),
        checkColor: WidgetStatePropertyAll(c.onAccent),
        side: BorderSide(color: c.strokeStrong, width: 1.5),
        shape: SaddleRadii.shape(6),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: c.accent,
        inactiveTrackColor: c.surfaceSunken,
        thumbColor: c.accent,
        overlayColor: c.accent.withValues(alpha: 0.14),
        trackHeight: 6,
        valueIndicatorColor: c.surfaceRaised,
        valueIndicatorTextStyle: t.numeric.copyWith(color: c.ink),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surfaceSunken,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: SaddleSpacing.lg,
          vertical: SaddleSpacing.md,
        ),
        hintStyle: t.body.copyWith(color: c.inkTertiary),
        labelStyle: t.callout.copyWith(color: c.inkSecondary),
        floatingLabelStyle: t.caption.copyWith(color: c.accent),
        errorStyle: t.footnote.copyWith(color: c.danger),
        border: const OutlineInputBorder(
          borderRadius: SaddleRadii.mdAll,
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: SaddleRadii.mdAll,
          borderSide: BorderSide(color: c.stroke),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: SaddleRadii.mdAll,
          borderSide: BorderSide(color: c.accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: SaddleRadii.mdAll,
          borderSide: BorderSide(color: c.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: SaddleRadii.mdAll,
          borderSide: BorderSide(color: c.danger, width: 1.5),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: c.surfaceRaised,
        modalBarrierColor: c.scrim.withValues(alpha: m.scrimOpacity),
        elevation: 0,
        showDragHandle: true,
        dragHandleColor: c.strokeStrong,
        dragHandleSize: const Size(36, 5),
        shape: SaddleRadii.shapeOf(SaddleRadii.sheetTop),
        clipBehavior: Clip.antiAlias,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: SaddleRadii.shape(
          SaddleRadii.xl,
          side: BorderSide(color: c.stroke),
        ),
        titleTextStyle: t.title2.copyWith(color: c.ink),
        contentTextStyle: t.body.copyWith(color: c.inkSecondary),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.surfaceRaised,
        contentTextStyle: t.callout.copyWith(color: c.ink),
        actionTextColor: c.accent,
        elevation: 0,
        shape: SaddleRadii.shape(
          SaddleRadii.md,
          side: BorderSide(color: c.stroke),
        ),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: SaddleSpacing.listTileInsets,
        minVerticalPadding: SaddleSpacing.sm,
        iconColor: c.inkSecondary,
        textColor: c.ink,
        titleTextStyle: t.bodyStrong.copyWith(color: c.ink),
        subtitleTextStyle: t.footnote.copyWith(color: c.inkSecondary),
        shape: SaddleRadii.shape(SaddleRadii.md),
      ),
      dividerTheme: DividerThemeData(color: c.stroke, thickness: 1, space: 1),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.accent,
        linearTrackColor: c.surfaceSunken,
        circularTrackColor: c.surfaceSunken,
        linearMinHeight: 6,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: ShapeDecoration(
          color: c.surfaceRaised,
          shape: SaddleRadii.shape(
            SaddleRadii.xs,
            side: BorderSide(color: c.stroke),
          ),
        ),
        textStyle: t.footnote.copyWith(color: c.ink),
        padding: const EdgeInsets.symmetric(
          horizontal: SaddleSpacing.md,
          vertical: SaddleSpacing.sm,
        ),
      ),
      extensions: <ThemeExtension<dynamic>>[c, t, m],
    );
  }
}
