import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 화면 위쪽을 채우는 색면. 코드는 1.x부터 저장해 온 값이라 바꾸지 않는다.
enum BrioField {
  mint('emerald', Color(0xFFB4EBCF), Color(0xFF0F2A20), Color(0xFF1C4333), Color(0xFFA5E6C6)),
  sky('ocean', Color(0xFFAEE1F4), Color(0xFF0B2936), Color(0xFF163F4F), Color(0xFF9FDCF1)),
  iris('indigo', Color(0xFFCDD5FF), Color(0xFF171C47), Color(0xFF2A3166), Color(0xFFC0CAFF)),
  peach('coral', Color(0xFFFFCDBE), Color(0xFF3B1710), Color(0xFF5A2A1F), Color(0xFFFFC2B0)),
  stone('mono', Color(0xFFE2E5E3), Color(0xFF181B1A), Color(0xFF2E3331), Color(0xFFDDE2DF));

  const BrioField(this.code, this.light, this.ink, this.dark, this.glow);

  final String code;

  /// 밝은 화면의 색면과 그 위의 글자색.
  final Color light;
  final Color ink;

  /// 어두운 화면의 색면과 그 위의 글자색.
  final Color dark;
  final Color glow;

  static BrioField fromCode(String code) =>
      values.firstWhere((f) => f.code == code, orElse: () => mint);
}

@immutable
class Brio extends ThemeExtension<Brio> {
  const Brio({
    required this.isDark,
    required this.field,
    required this.onField,
    required this.canvas,
    required this.sunken,
    required this.raised,
    required this.line,
    required this.ink,
    required this.ink2,
    required this.ink3,
    required this.action,
    required this.onAction,
    required this.now,
    required this.danger,
  });

  factory Brio.of(BrioField f, Brightness b) => b == Brightness.light
      ? Brio(
          isDark: false,
          field: f.light,
          onField: f.ink,
          canvas: const Color(0xFFFFFFFF),
          sunken: Color.alphaBlend(f.light.withValues(alpha: 0.22), const Color(0xFFF7F9F8)),
          raised: const Color(0xFFFFFFFF),
          line: const Color(0xFFE3E8E5),
          ink: f.ink,
          ink2: Color.lerp(f.ink, Colors.white, 0.32)!,
          ink3: Color.lerp(f.ink, Colors.white, 0.45)!,
          action: f.ink,
          onAction: f.light,
          now: const Color(0xFFE8430F),
          danger: const Color(0xFFC0242C),
        )
      : Brio(
          isDark: true,
          field: f.dark,
          onField: f.glow,
          canvas: const Color(0xFF111413),
          sunken: const Color(0xFF262D29),
          raised: const Color(0xFF1C211F),
          line: const Color(0xFF2B312E),
          ink: const Color(0xFFEBF0ED),
          ink2: const Color(0xFFB0BAB5),
          ink3: const Color(0xFF8C9791),
          action: f.glow,
          onAction: f.ink,
          now: const Color(0xFFFF7A4A),
          danger: const Color(0xFFFF8B87),
        );

  final bool isDark;
  final Color field, onField;
  final Color canvas, sunken, raised, line;
  final Color ink, ink2, ink3;
  final Color action, onAction;

  /// '지금'에만 쓰는 색.
  final Color now;
  final Color danger;

  @override
  Brio copyWith() => this;

  @override
  Brio lerp(Brio? o, double t) {
    if (o == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return Brio(
      isDark: t < 0.5 ? isDark : o.isDark,
      field: c(field, o.field),
      onField: c(onField, o.onField),
      canvas: c(canvas, o.canvas),
      sunken: c(sunken, o.sunken),
      raised: c(raised, o.raised),
      line: c(line, o.line),
      ink: c(ink, o.ink),
      ink2: c(ink2, o.ink2),
      ink3: c(ink3, o.ink3),
      action: c(action, o.action),
      onAction: c(onAction, o.onAction),
      now: c(now, o.now),
      danger: c(danger, o.danger),
    );
  }
}

extension BrioContext on BuildContext {
  Brio get brio => Theme.of(this).extension<Brio>()!;

  /// 움직임 줄이기를 켠 사용자에게는 바로 바뀐다.
  Duration motion(int ms) => MediaQuery.disableAnimationsOf(this)
      ? Duration.zero
      : Duration(milliseconds: ms);
}

const kFont = 'Pretendard';

/// 글자 모양은 모두 여기서 만든다. 가변 글꼴이라 굵기를 축 값으로도 함께 넘긴다.
TextStyle type(
  double size, {
  int weight = 400,
  Color? color,
  double? height,
  double? tracking,
  TextDecoration? decoration,
}) =>
    TextStyle(
      fontFamily: kFont,
      fontSize: size,
      fontWeight: FontWeight.values[(weight / 100).round().clamp(1, 9) - 1],
      fontVariations: [FontVariation('wght', weight.toDouble())],
      fontFeatures: const [FontFeature.tabularFigures()],
      color: color,
      height: height,
      // 큰 글자일수록 자간을 좁힌다.
      letterSpacing: tracking ?? (size >= 28 ? -size * 0.035 : -size * 0.012),
      decoration: decoration,
    );

ThemeData buildTheme(BrioField field, Brightness brightness) {
  final b = Brio.of(field, brightness);
  final scheme = ColorScheme(
    brightness: brightness,
    primary: b.action,
    onPrimary: b.onAction,
    primaryContainer: b.field,
    onPrimaryContainer: b.onField,
    secondary: b.action,
    onSecondary: b.onAction,
    secondaryContainer: b.field,
    onSecondaryContainer: b.onField,
    tertiary: b.now,
    onTertiary: Colors.white,
    error: b.danger,
    onError: b.isDark ? const Color(0xFF3A0A0C) : Colors.white,
    surface: b.canvas,
    onSurface: b.ink,
    onSurfaceVariant: b.ink2,
    surfaceContainerLowest: b.canvas,
    surfaceContainerLow: b.raised,
    surfaceContainer: b.raised,
    surfaceContainerHigh: b.raised,
    surfaceContainerHighest: b.sunken,
    outline: b.ink3,
    outlineVariant: b.line,
    inverseSurface: b.isDark ? const Color(0xFFEBF0ED) : field.ink,
    onInverseSurface: b.isDark ? const Color(0xFF111413) : Colors.white,
    inversePrimary: b.isDark ? field.ink : field.light,
    surfaceTint: Colors.transparent,
  );
  final text = TextTheme(
    headlineSmall: type(22, weight: 700, color: b.ink),
    titleLarge: type(20, weight: 700, color: b.ink),
    titleMedium: type(16, weight: 600, color: b.ink),
    titleSmall: type(14, weight: 600, color: b.ink),
    bodyLarge: type(16, color: b.ink, height: 1.45),
    bodyMedium: type(15, color: b.ink, height: 1.45),
    bodySmall: type(13, color: b.ink2, height: 1.4),
    labelLarge: type(15, weight: 600, color: b.ink),
    labelMedium: type(13, weight: 600, color: b.ink2),
    labelSmall: type(12, weight: 500, color: b.ink2),
  );
  const buttonShape = StadiumBorder();
  const buttonPadding = EdgeInsets.symmetric(horizontal: 20, vertical: 13);
  return ThemeData(
    useMaterial3: true,
    fontFamily: kFont,
    colorScheme: scheme,
    scaffoldBackgroundColor: b.canvas,
    textTheme: text,
    extensions: [b],
    splashFactory: InkSparkle.splashFactory,
    dividerTheme: DividerThemeData(color: b.line, thickness: 1, space: 1),
    appBarTheme: AppBarTheme(
      backgroundColor: b.canvas,
      foregroundColor: b.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: type(20, weight: 700, color: b.ink),
      systemOverlayStyle: overlayFor(b),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: b.action,
        foregroundColor: b.onAction,
        padding: buttonPadding,
        shape: buttonShape,
        textStyle: type(15, weight: 700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: b.ink,
        padding: buttonPadding,
        shape: buttonShape,
        side: BorderSide(color: b.ink3),
        textStyle: type(15, weight: 600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: b.ink,
        shape: buttonShape,
        textStyle: type(14, weight: 700),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? b.onAction : b.ink3),
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? b.action : b.sunken),
      trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? b.action : b.ink3),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: b.raised,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titleTextStyle: type(20, weight: 700, color: b.ink),
      contentTextStyle: type(15, color: b.ink2, height: 1.5),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: b.raised,
      modalBarrierColor: Colors.black.withValues(alpha: b.isDark ? 0.6 : 0.36),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: scheme.inverseSurface,
      contentTextStyle: type(14, weight: 500, color: scheme.onInverseSurface),
      actionTextColor: scheme.inversePrimary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      hintStyle: type(15, color: b.ink3),
      labelStyle: type(14, color: b.ink2),
      filled: true,
      fillColor: b.sunken,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: b.ink, width: 1.5),
      ),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: b.now,
      selectionHandleColor: b.now,
      selectionColor: b.now.withValues(alpha: 0.24),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: b.action,
      linearTrackColor: b.line,
    ),
  );
}

/// 색면이 상태바 밑까지 올라오므로 상태바 글자색도 함께 정한다.
SystemUiOverlayStyle overlayFor(Brio b) =>
    (b.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
    );
