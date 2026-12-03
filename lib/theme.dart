// Flutter 3.41에서는 material이 같은 이름을 내보내 경고가 나지만, 이후 버전은 이 import가 필요하다.
// ignore: unnecessary_import
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 차분하고 안정적인 BrioDo 브랜드 액센트 프리셋.
/// 코드('indigo' 등)는 기존 설정 호환을 위해 유지한다.
enum BrioAccent {
  indigo(
    code: 'indigo',
    label: '블루',
    lightPrimary: Color(0xFF3A67C8),
    lightFill: Color(0xFF3A67C8),
    lightSoft: Color(0xFFEAF0FA),
    lightOnSoft: Color(0xFF284A94),
    darkPrimary: Color(0xFF7CA0EA),
    darkFill: Color(0xFF466EC2),
    darkSoft: Color(0xFF1E2738),
    darkOnSoft: Color(0xFFB8CEFA),
  ),
  ocean(
    code: 'ocean',
    label: '틸',
    lightPrimary: Color(0xFF287E8C),
    lightFill: Color(0xFF287E8C),
    lightSoft: Color(0xFFE6F3F5),
    lightOnSoft: Color(0xFF1C5A64),
    darkPrimary: Color(0xFF64B4C2),
    darkFill: Color(0xFF327D8B),
    darkSoft: Color(0xFF1A2B2F),
    darkOnSoft: Color(0xFFA8DCE5),
  ),
  emerald(
    code: 'emerald',
    label: '세이지',
    lightPrimary: Color(0xFF2F855A),
    lightFill: Color(0xFF2F855A),
    lightSoft: Color(0xFFE8F4EE),
    lightOnSoft: Color(0xFF1F5E3E),
    darkPrimary: Color(0xFF63B389),
    darkFill: Color(0xFF36805B),
    darkSoft: Color(0xFF192A22),
    darkOnSoft: Color(0xFFA7DFC1),
  ),
  coral(
    code: 'coral',
    label: '테라코타',
    lightPrimary: Color(0xFFC25450),
    lightFill: Color(0xFFC25450),
    lightSoft: Color(0xFFFAECEB),
    lightOnSoft: Color(0xFF8C3936),
    darkPrimary: Color(0xFFDF817D),
    darkFill: Color(0xFFB85854),
    darkSoft: Color(0xFF2C1E1E),
    darkOnSoft: Color(0xFFF0B7B4),
  ),
  mono(
    code: 'mono',
    label: '모노',
    lightPrimary: Color(0xFF1C1B19),
    lightFill: Color(0xFF1C1B19),
    lightSoft: Color(0xFFEFECE5),
    lightOnSoft: Color(0xFF1C1B19),
    darkPrimary: Color(0xFFECE9E2),
    darkFill: Color(0xFF4A4741),
    darkSoft: Color(0xFF2A2826),
    darkOnSoft: Color(0xFFECE9E2),
  );

  const BrioAccent({
    required this.code,
    required this.label,
    required this.lightPrimary,
    required this.lightFill,
    required this.lightSoft,
    required this.lightOnSoft,
    required this.darkPrimary,
    required this.darkFill,
    required this.darkSoft,
    required this.darkOnSoft,
  });

  final String code;
  final String label;
  final Color lightPrimary;
  final Color lightFill;
  final Color lightSoft;
  final Color lightOnSoft;
  final Color darkPrimary;
  final Color darkFill;
  final Color darkSoft;
  final Color darkOnSoft;

  static BrioAccent fromCode(String code) {
    for (final a in BrioAccent.values) {
      if (a.code == code) return a;
    }
    return BrioAccent.mono;
  }
}

/// 종이와 잉크를 본뜬 디자인 토큰.
/// 바탕은 따뜻한 미색, 글자와 기본 강조는 잉크색 하나로 두고, 색은 뜻이 있을 때(긴급·기한 지남·완료)만 쓴다.
/// 그림자·그라데이션 없이 가는 선으로만 구획한다.
@immutable
class BrioThemeTokens extends ThemeExtension<BrioThemeTokens> {
  const BrioThemeTokens({
    required this.isDark,
    required this.canvas,
    required this.surface,
    required this.surfaceElevated,
    required this.surfaceSubtle,
    required this.borderSubtle,
    required this.borderStrong,
    required this.inkPrimary,
    required this.inkSecondary,
    required this.inkMuted,
    required this.brand,
    required this.brandFill,
    required this.brandGradientEnd,
    required this.brandSoft,
    required this.brandOnSoft,
    required this.spark,
    required this.sparkSoft,
    required this.sparkOnSoft,
    required this.success,
    required this.successSoft,
    required this.successOnSoft,
    required this.warning,
    required this.warningSoft,
    required this.warningOnSoft,
    required this.urgent,
    required this.urgentSoft,
    required this.urgentOnSoft,
    required this.low,
    required this.lowSoft,
    required this.cardShadow,
  });

  final bool isDark;
  final Color canvas;
  final Color surface;
  final Color surfaceElevated;
  final Color surfaceSubtle;
  final Color borderSubtle;
  final Color borderStrong;
  final Color inkPrimary;
  final Color inkSecondary;
  final Color inkMuted;
  final Color brand;
  final Color brandFill;
  final Color brandGradientEnd;
  final Color brandSoft;
  final Color brandOnSoft;
  final Color spark;
  final Color sparkSoft;
  final Color sparkOnSoft;
  final Color success;
  final Color successSoft;
  final Color successOnSoft;
  final Color warning;
  final Color warningSoft;
  final Color warningOnSoft;
  final Color urgent;
  final Color urgentSoft;
  final Color urgentOnSoft;
  final Color low;
  final Color lowSoft;
  final Color cardShadow;

  factory BrioThemeTokens.light(BrioAccent accent) => BrioThemeTokens(
        isDark: false,
        canvas: const Color(0xFFF7F5F0),
        surface: const Color(0xFFFFFFFF),
        surfaceElevated: const Color(0xFFFFFFFF),
        surfaceSubtle: const Color(0xFFEFECE5),
        borderSubtle: const Color(0xFFE4E0D7),
        borderStrong: const Color(0xFFCFC9BD),
        inkPrimary: const Color(0xFF1C1B19),
        inkSecondary: const Color(0xFF5F5B53),
        inkMuted: const Color(0xFF8E897F),
        brand: accent.lightPrimary,
        brandFill: accent.lightFill,
        brandGradientEnd: accent.lightFill,
        brandSoft: accent.lightSoft,
        brandOnSoft: accent.lightOnSoft,
        spark: const Color(0xFFB07822),
        sparkSoft: const Color(0xFFFAF2E3),
        sparkOnSoft: const Color(0xFF7F5414),
        success: const Color(0xFF2F855A),
        successSoft: const Color(0xFFE8F4EE),
        successOnSoft: const Color(0xFF1F5E3E),
        warning: const Color(0xFFB07822),
        warningSoft: const Color(0xFFFAF2E3),
        warningOnSoft: const Color(0xFF7F5414),
        urgent: const Color(0xFFC04545),
        urgentSoft: const Color(0xFFFCECEC),
        urgentOnSoft: const Color(0xFF8F2E2E),
        low: const Color(0xFF7A756C),
        lowSoft: const Color(0xFFEFECE5),
        cardShadow: const Color(0x0A15181E),
      );

  factory BrioThemeTokens.dark(BrioAccent accent) => BrioThemeTokens(
        isDark: true,
        canvas: const Color(0xFF151412),
        surface: const Color(0xFF1C1B19),
        surfaceElevated: const Color(0xFF232220),
        surfaceSubtle: const Color(0xFF2A2826),
        borderSubtle: const Color(0xFF312F2C),
        borderStrong: const Color(0xFF44413C),
        inkPrimary: const Color(0xFFECE9E2),
        inkSecondary: const Color(0xFFA39E94),
        inkMuted: const Color(0xFF6F6A62),
        brand: accent.darkPrimary,
        brandFill: accent.darkFill,
        brandGradientEnd: accent.darkFill,
        brandSoft: accent.darkSoft,
        brandOnSoft: accent.darkOnSoft,
        spark: const Color(0xFFCFA055),
        sparkSoft: const Color(0xFF272219),
        sparkOnSoft: const Color(0xFFDFBC82),
        success: const Color(0xFF55A67E),
        successSoft: const Color(0xFF182720),
        successOnSoft: const Color(0xFF93CFB0),
        warning: const Color(0xFFCFA055),
        warningSoft: const Color(0xFF272219),
        warningOnSoft: const Color(0xFFDFBC82),
        urgent: const Color(0xFFD46E6E),
        urgentSoft: const Color(0xFF2A1E1F),
        urgentOnSoft: const Color(0xFFE4A1A1),
        low: const Color(0xFF948F85),
        lowSoft: const Color(0xFF2A2826),
        cardShadow: const Color(0x28000000),
      );

  @override
  BrioThemeTokens copyWith({
    bool? isDark,
    Color? canvas,
    Color? surface,
    Color? surfaceElevated,
    Color? surfaceSubtle,
    Color? borderSubtle,
    Color? borderStrong,
    Color? inkPrimary,
    Color? inkSecondary,
    Color? inkMuted,
    Color? brand,
    Color? brandFill,
    Color? brandGradientEnd,
    Color? brandSoft,
    Color? brandOnSoft,
    Color? spark,
    Color? sparkSoft,
    Color? sparkOnSoft,
    Color? success,
    Color? successSoft,
    Color? successOnSoft,
    Color? warning,
    Color? warningSoft,
    Color? warningOnSoft,
    Color? urgent,
    Color? urgentSoft,
    Color? urgentOnSoft,
    Color? low,
    Color? lowSoft,
    Color? cardShadow,
  }) =>
      BrioThemeTokens(
        isDark: isDark ?? this.isDark,
        canvas: canvas ?? this.canvas,
        surface: surface ?? this.surface,
        surfaceElevated: surfaceElevated ?? this.surfaceElevated,
        surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
        borderSubtle: borderSubtle ?? this.borderSubtle,
        borderStrong: borderStrong ?? this.borderStrong,
        inkPrimary: inkPrimary ?? this.inkPrimary,
        inkSecondary: inkSecondary ?? this.inkSecondary,
        inkMuted: inkMuted ?? this.inkMuted,
        brand: brand ?? this.brand,
        brandFill: brandFill ?? this.brandFill,
        brandGradientEnd: brandGradientEnd ?? this.brandGradientEnd,
        brandSoft: brandSoft ?? this.brandSoft,
        brandOnSoft: brandOnSoft ?? this.brandOnSoft,
        spark: spark ?? this.spark,
        sparkSoft: sparkSoft ?? this.sparkSoft,
        sparkOnSoft: sparkOnSoft ?? this.sparkOnSoft,
        success: success ?? this.success,
        successSoft: successSoft ?? this.successSoft,
        successOnSoft: successOnSoft ?? this.successOnSoft,
        warning: warning ?? this.warning,
        warningSoft: warningSoft ?? this.warningSoft,
        warningOnSoft: warningOnSoft ?? this.warningOnSoft,
        urgent: urgent ?? this.urgent,
        urgentSoft: urgentSoft ?? this.urgentSoft,
        urgentOnSoft: urgentOnSoft ?? this.urgentOnSoft,
        low: low ?? this.low,
        lowSoft: lowSoft ?? this.lowSoft,
        cardShadow: cardShadow ?? this.cardShadow,
      );

  @override
  BrioThemeTokens lerp(ThemeExtension<BrioThemeTokens>? other, double t) {
    if (other is! BrioThemeTokens) return this;
    return BrioThemeTokens(
      isDark: t < 0.5 ? isDark : other.isDark,
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      inkPrimary: Color.lerp(inkPrimary, other.inkPrimary, t)!,
      inkSecondary: Color.lerp(inkSecondary, other.inkSecondary, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      brand: Color.lerp(brand, other.brand, t)!,
      brandFill: Color.lerp(brandFill, other.brandFill, t)!,
      brandGradientEnd:
          Color.lerp(brandGradientEnd, other.brandGradientEnd, t)!,
      brandSoft: Color.lerp(brandSoft, other.brandSoft, t)!,
      brandOnSoft: Color.lerp(brandOnSoft, other.brandOnSoft, t)!,
      spark: Color.lerp(spark, other.spark, t)!,
      sparkSoft: Color.lerp(sparkSoft, other.sparkSoft, t)!,
      sparkOnSoft: Color.lerp(sparkOnSoft, other.sparkOnSoft, t)!,
      success: Color.lerp(success, other.success, t)!,
      successSoft: Color.lerp(successSoft, other.successSoft, t)!,
      successOnSoft: Color.lerp(successOnSoft, other.successOnSoft, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      warningOnSoft: Color.lerp(warningOnSoft, other.warningOnSoft, t)!,
      urgent: Color.lerp(urgent, other.urgent, t)!,
      urgentSoft: Color.lerp(urgentSoft, other.urgentSoft, t)!,
      urgentOnSoft: Color.lerp(urgentOnSoft, other.urgentOnSoft, t)!,
      low: Color.lerp(low, other.low, t)!,
      lowSoft: Color.lerp(lowSoft, other.lowSoft, t)!,
      cardShadow: Color.lerp(cardShadow, other.cardShadow, t)!,
    );
  }
}

extension BrioThemeContext on BuildContext {
  BrioThemeTokens get brio =>
      Theme.of(this).extension<BrioThemeTokens>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? BrioThemeTokens.dark(BrioAccent.mono)
          : BrioThemeTokens.light(BrioAccent.mono));
}

/// 숫자 전용 탭 정렬 스타일 (날짜/시간/통계/진행률).
class BrioNumStyle {
  BrioNumStyle._();

  static TextStyle of({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w600,
    Color? color,
    double? letterSpacing,
  }) =>
      TextStyle(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
        letterSpacing: letterSpacing,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}

/// 하위 호환용 브랜드 색상 헬퍼.
class BrioColors {
  BrioColors._();

  static const primary = Color(0xFF3A67C8);
  static const primaryContainer = Color(0xFFEAF0FA);
  static const onPrimaryContainer = Color(0xFF284A94);

  static const secondary = Color(0xFF3A67C8);
  static const secondaryContainer = Color(0xFFEAF0FA);
  static const onSecondaryContainer = Color(0xFF284A94);

  static const success = Color(0xFF2F855A);
  static const successContainer = Color(0xFFE8F4EE);

  static const warning = Color(0xFFB07822);
  static const warningContainer = Color(0xFFFAF2E3);

  static const urgent = Color(0xFFC04545);
  static const urgentContainer = Color(0xFFFCECEC);

  static const darkPrimary = Color(0xFF7CA0EA);
  static const darkBackground = Color(0xFF151412);
  static const darkSurface = Color(0xFF1C1B19);

  static Color successOf(BuildContext ctx) => ctx.brio.success;
  static Color warningOf(BuildContext ctx) => ctx.brio.warning;
  static Color urgentOf(BuildContext ctx) => ctx.brio.urgent;

  static Color successContainerOf(BuildContext ctx) => ctx.brio.successSoft;
  static Color warningContainerOf(BuildContext ctx) => ctx.brio.warningSoft;
  static Color urgentContainerOf(BuildContext ctx) => ctx.brio.urgentSoft;
}

/// 메모이즈된 Material 3 테마 빌더.
class AppTheme {
  static final Map<String, ThemeData> _cache = {};

  static ThemeData light({String accent = 'mono'}) =>
      _cache.putIfAbsent('light_$accent', () {
        final a = BrioAccent.fromCode(accent);
        final tokens = BrioThemeTokens.light(a);
        final cs = ColorScheme(
          brightness: Brightness.light,
          primary: tokens.brandFill,
          onPrimary: Colors.white,
          primaryContainer: tokens.brandSoft,
          onPrimaryContainer: tokens.brandOnSoft,
          secondary: tokens.brandFill,
          onSecondary: Colors.white,
          secondaryContainer: tokens.surfaceSubtle,
          onSecondaryContainer: tokens.inkPrimary,
          tertiary: tokens.success,
          onTertiary: Colors.white,
          tertiaryContainer: tokens.successSoft,
          onTertiaryContainer: tokens.successOnSoft,
          error: tokens.urgent,
          onError: Colors.white,
          errorContainer: tokens.urgentSoft,
          onErrorContainer: tokens.urgentOnSoft,
          surface: tokens.surface,
          onSurface: tokens.inkPrimary,
          surfaceContainerHighest: tokens.surfaceSubtle,
          onSurfaceVariant: tokens.inkSecondary,
          outline: tokens.borderStrong,
          outlineVariant: tokens.borderSubtle,
          shadow: Colors.black,
          scrim: Colors.black,
          inverseSurface: const Color(0xFF1C1B19),
          onInverseSurface: const Color(0xFFECE9E2),
          inversePrimary: a.darkPrimary,
        );
        return _build(cs, tokens);
      });

  static ThemeData dark({String accent = 'mono'}) =>
      _cache.putIfAbsent('dark_$accent', () {
        final a = BrioAccent.fromCode(accent);
        final tokens = BrioThemeTokens.dark(a);
        final cs = ColorScheme(
          brightness: Brightness.dark,
          primary: tokens.brandFill,
          onPrimary: Colors.white,
          primaryContainer: tokens.brandSoft,
          onPrimaryContainer: tokens.brandOnSoft,
          secondary: tokens.brandFill,
          onSecondary: Colors.white,
          secondaryContainer: tokens.surfaceSubtle,
          onSecondaryContainer: tokens.inkPrimary,
          tertiary: tokens.success,
          onTertiary: Colors.white,
          tertiaryContainer: tokens.successSoft,
          onTertiaryContainer: tokens.successOnSoft,
          error: tokens.urgent,
          onError: Colors.white,
          errorContainer: tokens.urgentSoft,
          onErrorContainer: tokens.urgentOnSoft,
          surface: tokens.surface,
          onSurface: tokens.inkPrimary,
          surfaceContainerHighest: tokens.surfaceSubtle,
          onSurfaceVariant: tokens.inkSecondary,
          outline: tokens.borderStrong,
          outlineVariant: tokens.borderSubtle,
          shadow: Colors.black,
          scrim: Colors.black,
          inverseSurface: const Color(0xFFECE9E2),
          onInverseSurface: const Color(0xFF151412),
          inversePrimary: a.lightPrimary,
        );
        return _build(cs, tokens);
      });

  static ThemeData _build(ColorScheme cs, BrioThemeTokens tokens) => ThemeData(
        useMaterial3: true,
        colorScheme: cs,
        scaffoldBackgroundColor: tokens.canvas,
        extensions: [tokens],
        splashFactory: InkRipple.splashFactory,
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: CupertinoPageTransitionsBuilder(),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
            TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
            TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
            TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
          },
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: tokens.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: tokens.borderSubtle, width: 1),
          ),
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: tokens.canvas,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          systemOverlayStyle: tokens.isDark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          iconTheme: IconThemeData(color: tokens.inkPrimary),
          titleTextStyle: TextStyle(
            color: tokens.inkPrimary,
            fontSize: 19,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
          ),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: tokens.surfaceElevated,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: tokens.borderSubtle),
          ),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: tokens.surfaceSubtle,
          selectedColor: tokens.brandSoft,
          labelStyle: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: tokens.inkPrimary,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
            side: BorderSide(color: tokens.borderSubtle),
          ),
        ),
        listTileTheme: const ListTileThemeData(
          contentPadding: EdgeInsets.symmetric(horizontal: 16),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            elevation: 0,
            backgroundColor: tokens.brandFill,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            textStyle: const TextStyle(
              fontWeight: FontWeight.w600,
              letterSpacing: -0.1,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: tokens.inkPrimary,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            side: BorderSide(color: tokens.borderStrong),
            textStyle: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: tokens.brand,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            textStyle: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: tokens.isDark
              ? const Color(0xFF2A2826)
              : const Color(0xFF1C1B19),
          contentTextStyle: const TextStyle(
            color: Color(0xFFECE9E2),
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: tokens.brandFill,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        dividerTheme: DividerThemeData(
          color: tokens.borderSubtle,
          thickness: 1,
          space: 1,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: tokens.surfaceSubtle,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: tokens.borderSubtle),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: tokens.borderSubtle),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: tokens.brand, width: 1.5),
          ),
        ),
        bottomSheetTheme: BottomSheetThemeData(
          backgroundColor: tokens.surfaceElevated,
          surfaceTintColor: Colors.transparent,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
          ),
        ),
      );
}
