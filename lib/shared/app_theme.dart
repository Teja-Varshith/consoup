import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:indian_constitution/shared/app_colors.dart';

/// Reading tokens Material has no slot for.
///
/// Article screens read these instead of hardcoding text styles:
/// `Theme.of(context).reading.articleBody`.
@immutable
class AppReadingTheme extends ThemeExtension<AppReadingTheme> {
  /// Headline of an article page.
  final TextStyle articleTitle;

  /// Standfirst / intro paragraph, set larger than the body.
  final TextStyle articleLead;

  /// The workhorse: long-form body copy, serif, generous line height.
  final TextStyle articleBody;

  final TextStyle pullQuote;

  /// "3 min read · Polity" — small, tracked-out, muted.
  final TextStyle meta;

  /// Marker colour for highlighted passages.
  final Color highlight;

  /// Hairline colour for in-article rules.
  final Color rule;

  const AppReadingTheme({
    required this.articleTitle,
    required this.articleLead,
    required this.articleBody,
    required this.pullQuote,
    required this.meta,
    required this.highlight,
    required this.rule,
  });

  @override
  AppReadingTheme copyWith({
    TextStyle? articleTitle,
    TextStyle? articleLead,
    TextStyle? articleBody,
    TextStyle? pullQuote,
    TextStyle? meta,
    Color? highlight,
    Color? rule,
  }) {
    return AppReadingTheme(
      articleTitle: articleTitle ?? this.articleTitle,
      articleLead: articleLead ?? this.articleLead,
      articleBody: articleBody ?? this.articleBody,
      pullQuote: pullQuote ?? this.pullQuote,
      meta: meta ?? this.meta,
      highlight: highlight ?? this.highlight,
      rule: rule ?? this.rule,
    );
  }

  @override
  AppReadingTheme lerp(ThemeExtension<AppReadingTheme>? other, double t) {
    if (other is! AppReadingTheme) return this;
    return AppReadingTheme(
      articleTitle: TextStyle.lerp(articleTitle, other.articleTitle, t)!,
      articleLead: TextStyle.lerp(articleLead, other.articleLead, t)!,
      articleBody: TextStyle.lerp(articleBody, other.articleBody, t)!,
      pullQuote: TextStyle.lerp(pullQuote, other.pullQuote, t)!,
      meta: TextStyle.lerp(meta, other.meta, t)!,
      highlight: Color.lerp(highlight, other.highlight, t)!,
      rule: Color.lerp(rule, other.rule, t)!,
    );
  }
}

extension AppThemeAccess on ThemeData {
  /// Never null in this app — [AppTheme.light] always registers the extension.
  AppReadingTheme get reading => extension<AppReadingTheme>()!;
}

/// The app's single source of visual truth.
///
/// Two families only: **Lora** (serif) carries headings and article body —
/// it is the editorial voice — while **Inter** (sans) handles all UI chrome,
/// so buttons and meta never compete with the prose.
class AppTheme {
  AppTheme._();

  static TextStyle _serif({
    required double size,
    FontWeight weight = FontWeight.w400,
    double height = 1.3,
    double letterSpacing = 0,
    Color color = AppColors.ink,
    FontStyle? fontStyle,
  }) {
    return TextStyle(
      fontFamily: 'Lora',
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: letterSpacing,
      color: color,
      fontStyle: fontStyle,
    );
  }

  static TextStyle _sans({
    required double size,
    FontWeight weight = FontWeight.w400,
    double height = 1.4,
    double letterSpacing = 0,
    Color color = AppColors.ink,
  }) {
    return TextStyle(
      fontFamily: 'Inter',
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: letterSpacing,
      color: color,
    );
  }

  static const _scheme = ColorScheme.light(
    primary: AppColors.chakra,
    onPrimary: AppColors.surface,
    primaryContainer: Color(0xFFDCE5EE),
    onPrimaryContainer: AppColors.chakraDeep,
    secondary: AppColors.seal,
    onSecondary: AppColors.surface,
    secondaryContainer: Color(0xFFDCE8DF),
    onSecondaryContainer: Color(0xFF12401F),
    tertiary: AppColors.saffron,
    onTertiary: AppColors.surface,
    tertiaryContainer: Color(0xFFF6E3D3),
    onTertiaryContainer: Color(0xFF5A2D0A),
    surface: AppColors.surface,
    onSurface: AppColors.ink,
    surfaceContainerHighest: AppColors.surfaceSunken,
    onSurfaceVariant: AppColors.inkSoft,
    outline: AppColors.rule,
    outlineVariant: AppColors.rule,
    error: AppColors.danger,
    onError: AppColors.surface,
  );

  static ThemeData get light {
    final base = ThemeData(useMaterial3: true, colorScheme: _scheme);

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.paper,
      canvasColor: AppColors.paper,
      splashFactory: InkSparkle.splashFactory,
      textTheme: _textTheme,
      extensions: <ThemeExtension<dynamic>>[_reading],

      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.paper,
        surfaceTintColor: Colors.transparent,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: _serif(
          size: 20,
          weight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
        // A hairline rule instead of a shadow — the page continues below it.
        shape: const Border(bottom: BorderSide(color: AppColors.rule)),
        systemOverlayStyle: SystemUiOverlayStyle.dark.copyWith(
          statusBarColor: Colors.transparent,
        ),
      ),

      cardTheme: CardThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.rule),
        ),
      ),

      // Topic tags and read-time pills.
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surfaceSunken,
        selectedColor: AppColors.chakra,
        checkmarkColor: AppColors.surface,
        side: const BorderSide(color: AppColors.rule),
        labelStyle: _sans(
          size: 12,
          weight: FontWeight.w600,
          letterSpacing: 0.2,
          color: WidgetStateColor.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? AppColors.surface
                : AppColors.inkSoft,
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        shape: const StadiumBorder(),
      ),

      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.inkSoft,
          selectedBackgroundColor: AppColors.chakra,
          selectedForegroundColor: AppColors.surface,
          side: const BorderSide(color: AppColors.ruleStrong),
          textStyle: _sans(size: 14, weight: FontWeight.w600),
        ),
      ),

      dividerTheme: const DividerThemeData(
        color: AppColors.rule,
        thickness: 1,
        space: 1,
      ),

      listTileTheme: const ListTileThemeData(
        iconColor: AppColors.inkSoft,
        textColor: AppColors.ink,
      ),

      // For article search, once it lands.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        hintStyle: _sans(size: 15, color: AppColors.inkMuted),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.rule),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.rule),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.chakra, width: 1.6),
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.chakra,
          foregroundColor: AppColors.surface,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: _sans(size: 16, weight: FontWeight.w600),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.chakra,
          side: const BorderSide(color: AppColors.ruleStrong),
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: _sans(size: 16, weight: FontWeight.w600),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.chakra,
          textStyle: _sans(size: 15, weight: FontWeight.w600),
        ),
      ),

      // AwesomeSnackbarContent paints its own surface, so the SnackBar itself
      // must stay transparent.
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),

      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.chakra,
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titleTextStyle: _serif(size: 19, weight: FontWeight.w700),
        contentTextStyle: _sans(
          size: 15,
          height: 1.5,
          color: AppColors.inkSoft,
        ),
      ),
    );
  }

  static final TextTheme _textTheme = TextTheme(
    // Display / headline / title — serif, the editorial voice.
    displayLarge: _serif(
      size: 40,
      weight: FontWeight.w700,
      height: 1.12,
      letterSpacing: -1,
    ),
    displayMedium: _serif(
      size: 34,
      weight: FontWeight.w700,
      height: 1.14,
      letterSpacing: -0.8,
    ),
    displaySmall: _serif(
      size: 28,
      weight: FontWeight.w700,
      height: 1.18,
      letterSpacing: -0.6,
    ),
    headlineLarge: _serif(
      size: 28,
      weight: FontWeight.w700,
      height: 1.18,
      letterSpacing: -0.6,
    ),
    headlineMedium: _serif(
      size: 24,
      weight: FontWeight.w700,
      height: 1.2,
      letterSpacing: -0.5,
    ),
    headlineSmall: _serif(
      size: 21,
      weight: FontWeight.w700,
      height: 1.24,
      letterSpacing: -0.4,
    ),
    titleLarge: _serif(size: 19, weight: FontWeight.w600, height: 1.26),
    titleMedium: _serif(size: 17, weight: FontWeight.w600, height: 1.3),
    titleSmall: _sans(size: 14, weight: FontWeight.w600, height: 1.3),

    // Body / label — sans, the interface voice.
    bodyLarge: _sans(size: 16, height: 1.55),
    bodyMedium: _sans(size: 14, height: 1.55, color: AppColors.inkSoft),
    bodySmall: _sans(size: 12.5, height: 1.45, color: AppColors.inkMuted),
    labelLarge: _sans(size: 15, weight: FontWeight.w600),
    labelMedium: _sans(
      size: 13,
      weight: FontWeight.w600,
      color: AppColors.inkSoft,
    ),
    labelSmall: _sans(
      size: 11.5,
      weight: FontWeight.w500,
      letterSpacing: 0.4,
      color: AppColors.inkMuted,
    ),
  );

  static final AppReadingTheme _reading = AppReadingTheme(
    articleTitle: _serif(
      size: 26,
      weight: FontWeight.w700,
      height: 1.22,
      letterSpacing: -0.4,
    ),
    articleLead: _serif(size: 18.5, height: 1.55, color: AppColors.inkSoft),
    // 17/1.65 — the comfortable range for sustained reading on a phone.
    articleBody: _serif(size: 17, height: 1.65),
    pullQuote: _serif(
      size: 19,
      height: 1.5,
      color: AppColors.chakra,
      fontStyle: FontStyle.italic,
    ),
    meta: _sans(size: 13, height: 1.4, color: AppColors.inkMuted),
    highlight: AppColors.highlight,
    rule: AppColors.rule,
  );
}
