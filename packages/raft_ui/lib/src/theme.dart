import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:raft_theme/raft_theme.dart';

import 'control_typography.dart';
import 'interaction.dart' show RaftInteraction;
import 'viewport_breakpoints.dart' show raftBreakpointWidth;
import 'tokens/tokens.dart';

class RaftAppearance {
  const RaftAppearance({this.mode = ThemeMode.system});
  final ThemeMode mode;

  RaftAppearance copyWith({ThemeMode? mode}) =>
      RaftAppearance(mode: mode ?? this.mode);

  RaftThemePack get pack => builtInRaftTheme;
}

const String builtInRaftThemeId = raftThemePackId;

RaftThemeId raftThemeId({bool dark = false}) =>
    dark ? RaftThemeId.dark : RaftThemeId.light;

const List<String> _raftCjkChain = [
  'PingFang SC',
  'Hiragino Sans GB',
  'Microsoft YaHei',
  'Noto Sans SC',
];

Map<String, Color> raftColorMap(RaftTokenSet set) => Map.unmodifiable({
  for (final e in RaftPrimitiveColors.byCssName.entries)
    e.key.substring(2): e.value,
  ...set.colors.toCssMap(),
  ...set.product.toCssMap(),
  ...set.components.toCssMap(),
});

@immutable
class RaftUnderlineMetrics {
  const RaftUnderlineMetrics({required this.offset, required this.thickness});

  final double offset;
  final double thickness;

  static RaftUnderlineMetrics of(BuildContext context) =>
      RaftTokens.of(context).underline;

  @override
  bool operator ==(Object other) =>
      other is RaftUnderlineMetrics &&
      other.offset == offset &&
      other.thickness == thickness;

  @override
  int get hashCode => Object.hash(offset, thickness);
}

class RaftTokens extends ThemeExtension<RaftTokens> {
  const RaftTokens(
    this.dark,
    this.colors, {
    RaftTokenSet? tokens,
    RaftModeValues? mode,
    this.themeOverrides,
    this.textLocale,
    this.desktop = false,
    this.viewportWidth,
  }) : _tokens = tokens,
       _mode = mode;

  factory RaftTokens.theme({
    bool dark = false,
    RaftThemePack? pack,
    Locale? textLocale,
  }) {
    final themePack = pack ?? builtInRaftTheme;
    final mode = themePack.resolve(
      dark: dark,
      base: themePack.extendsId == builtInRaftTheme.id
          ? builtInRaftTheme
          : null,
    );
    final id = raftThemeId(dark: dark);
    final set = pack == null
        ? RaftTokenSet.of(id)
        : RaftTokenSet.fromPack(id, mode: mode, fonts: mode.fonts);
    return RaftTokens(
      dark,
      Map.unmodifiable({...raftColorMap(set), ...mode.colors, ...mode.palette}),
      tokens: set,
      mode: mode,
      themeOverrides: themePack.builtIn
          ? null
          : (dark ? themePack.dark : themePack.light),
      textLocale: textLocale,
    );
  }
  final bool dark;

  final bool desktop;

  final double? viewportWidth;

  final Locale? textLocale;
  final Map<String, Color> colors;
  final RaftTokenSet? _tokens;

  final RaftModeValues? _mode;

  RaftModeValues? get themeValues => _mode;

  final RaftModeValues? themeOverrides;

  RaftTokenSet get tokenSet =>
      _tokens ?? RaftTokenSet.of(raftThemeId(dark: dark));
  RaftSemanticColors get semantic => tokenSet.colors;
  RaftProductColors get product => tokenSet.product;
  RaftComponentColors get components => tokenSet.components;
  RaftThemeShadows get themeShadows => tokenSet.shadows;

  List<RaftCssShadow> shadowLayers(String role) => [
    for (final layer in _mode?.shadows[role] ?? const <RaftShadowSpec>[])
      RaftCssShadow(
        inset: layer.inset,
        offset: layer.offset,
        blur: layer.blur,
        spread: layer.spread,
        color: layer.color,
      ),
  ];
  RaftThemeMetrics get metrics => tokenSet.metrics;

  Color get ink => colors['foreground']!;
  Color get strong => colors['foreground-strong']!;
  Color get muted => colors['foreground-muted']!;
  Color get canvas => colors['layer-canvas']!;
  Color get sidebar => colors['layer-canvas-muted']!;
  Color get panel => colors['layer-panel']!;
  Color get card => colors['layer-card']!;
  Color get popover => colors['layer-popover']!;
  Color get line => colors['line-muted']!;
  Color get fieldLine => colors['line-field']!;
  Color get accent => colors['accent-strong']!;
  Color get accentSoft => colors['accent-soft']!;
  Color get accentFill => colors['accent']!;
  Color get primaryFill => colors['primary']!;
  String get bodyFont => metrics.sansFont;
  String get headingFont => metrics.headingFont;
  String get monoFont => metrics.monoFont;
  List<String> get fontFallback => switch (textLocale?.languageCode) {
    'zh'
        when textLocale?.scriptCode == 'Hant' ||
            textLocale?.scriptCode != 'Hans' &&
                const ['TW', 'HK', 'MO'].contains(textLocale?.countryCode) =>
      const [
        'Noto Sans CJK TC',
        'Noto Sans CJK SC',
        'Noto Sans CJK JP',
        'sans-serif',
      ],
    'zh' => const [
      ..._raftCjkChain,
      'Noto Sans CJK SC',
      'Noto Sans CJK JP',
      'sans-serif',
    ],
    'ko' => const [
      'Noto Sans CJK KR',
      'Noto Sans CJK JP',
      'Noto Sans CJK SC',
      'sans-serif',
    ],
    'ja' => const ['Noto Sans CJK JP', 'Noto Sans CJK SC', 'sans-serif'],
    _ => const [
      ..._raftCjkChain,
      'Noto Sans CJK JP',
      'Noto Sans CJK SC',
      'sans-serif',
    ],
  };

  double get radius => _mode?.geometry['radius.control'] ?? 8;
  double get fieldRadius => _mode?.geometry['radius.field'] ?? 6;
  double get border => _mode?.geometry['stroke.container'] ?? 1;

  String displayCase(String slot, String text) =>
      switch (_mode?.caseTransforms[slot]) {
        RaftCaseTransform.uppercase => text.toUpperCase(),
        RaftCaseTransform.lowercase => text.toLowerCase(),
        _ => text,
      };

  double size(String token, {required double fallback}) =>
      _mode?.geometry[token] ?? fallback;

  RaftTypeStyle typeSlot(String slot) {
    final spec = _mode?.type[slot];
    final base = RaftTypeScale.byName[slot]!;
    if (desktop && themeOverrides?.type[slot] == null) {
      final wide = RaftDesktopTypeScale.byName[slot];
      if (wide != null) return wide;
    }
    return spec == null
        ? base
        : RaftTypeStyle(
            spec.size,
            spec.line,
            fontWeight: spec.weight.round(),
            letterSpacingEm: spec.trackingEm,
          );
  }

  String option(String name, {required String or}) =>
      _mode?.options[name] ?? or;

  String fontFamily(String token, {String or = 'sans'}) =>
      switch (_mode?.fontRefs[token] ?? or) {
        'mono' => monoFont,
        'heading' => headingFont,
        _ => bodyFont,
      };

  List<String> fontFamilyFallback(String token, {String or = 'sans'}) =>
      (_mode?.fontRefs[token] ?? or) == 'mono'
      ? const ['monospace']
      : fontFallback;

  RaftUnderlineMetrics get underline =>
      const RaftUnderlineMetrics(offset: 2, thickness: 2);
  TextStyle get fieldStyle => TextStyle(
    locale: textLocale,
    fontFamily: headingFont,
    fontFamilyFallback: fontFallback,
    fontSize: metrics.fieldFontSize,
    height: metrics.fieldLineHeight / metrics.fieldFontSize,
    fontWeight: raftFontWeight(metrics.fieldFontWeight),
    letterSpacing: 0,
    color: ink,
  );

  List<BoxShadow> get shadows => themeShadows.sm.outer;

  List<BoxShadow> get focusShadows {
    final ring = shadowLayers('shadow.focusRing');
    if (ring.isEmpty) return shadows;
    return [
      for (final layer in ring.reversed)
        if (!layer.inset) layer.toBoxShadow(),
    ];
  }

  static RaftTokens of(BuildContext context) {
    final theme = Theme.of(context);
    final base =
        theme.extension<RaftTokens>() ??
        RaftTokens.theme(dark: theme.brightness == Brightness.dark);
    final band = raftBreakpointWidth(context);
    return band >= _desktopMinWidth && !RaftInteraction.of(context).touch
        ? base.withDesktop(band)
        : base;
  }

  static const double _desktopMinWidth = 768;
  static final Expando<Map<double, RaftTokens>> _desktopVariants =
      Expando<Map<double, RaftTokens>>('RaftTokens.desktop');

  RaftTokens withDesktop(double band) {
    if (desktop) return this;
    return (_desktopVariants[this] ??= {})[band] ??= RaftTokens(
      dark,
      colors,
      tokens: _tokens,
      mode: _mode,
      themeOverrides: themeOverrides,
      textLocale: textLocale,
      desktop: true,
      viewportWidth: band,
    );
  }

  @override
  RaftTokens copyWith({
    bool? dark,
    Map<String, Color>? colors,
    Locale? textLocale,
  }) => dark == null
      ? RaftTokens(
          this.dark,
          colors ?? this.colors,
          tokens: _tokens,
          mode: _mode,
          themeOverrides: themeOverrides,
          textLocale: textLocale ?? this.textLocale,
          desktop: desktop,
          viewportWidth: viewportWidth,
        )
      : RaftTokens.theme(dark: dark, textLocale: textLocale ?? this.textLocale);
  @override
  RaftTokens lerp(covariant RaftTokens? other, double t) =>
      other == null || t < .5 ? this : other;
}

@immutable
class RaftFieldRecipe {
  const RaftFieldRecipe(this.tokens);
  final RaftTokens tokens;
  Color fill({bool disabled = false}) =>
      tokens.colors[disabled ? 'fill-muted' : 'layer-card']!;
  Color placeholder({bool disabled = false}) =>
      tokens.colors[disabled ? 'foreground-disabled' : 'foreground-hint']!;

  Color border({bool disabled = false, bool hovered = false}) =>
      tokens.colors[disabled ? 'line-hairline' : 'line-strong']!;
}

@immutable
class RaftFieldInsetRecipe {
  const RaftFieldInsetRecipe(this.tokens);
  final RaftTokens tokens;
  Color get line => tokens.colors['field-inset-line']!;
  Color get top => tokens.colors['field-inset-top']!;
  Color get bottom => tokens.colors['field-inset-bottom']!;
  double get lineWidth => 1;
  double get topOffset => 1;
  double get topBlurRadius => 2;
  double get topBlurSigma => topBlurRadius / 2;
  double get bottomOffset => 1;

  RRect paddingBox(Rect rect, BorderRadius radius, double borderWidth) =>
      radius.toRRect(rect).deflate(borderWidth);
}

class RaftFieldBorder extends OutlineInputBorder {
  const RaftFieldBorder({
    super.borderSide,
    super.borderRadius,
    super.gapPadding,
    this.insets,
  });
  final RaftFieldInsetRecipe? insets;
  @override
  RaftFieldBorder copyWith({
    BorderSide? borderSide,
    BorderRadius? borderRadius,
    double? gapPadding,
  }) => RaftFieldBorder(
    borderSide: borderSide ?? this.borderSide,
    borderRadius: borderRadius ?? this.borderRadius,
    gapPadding: gapPadding ?? this.gapPadding,
    insets: insets,
  );
  RaftFieldBorder _interpolate(
    OutlineInputBorder a,
    OutlineInputBorder b,
    double t,
  ) => RaftFieldBorder(
    borderSide: BorderSide.lerp(a.borderSide, b.borderSide, t),
    borderRadius: BorderRadius.lerp(a.borderRadius, b.borderRadius, t)!,
    gapPadding: a.gapPadding + (b.gapPadding - a.gapPadding) * t,
    insets: t < .5
        ? (a is RaftFieldBorder ? a.insets : insets)
        : (b is RaftFieldBorder ? b.insets : insets),
  );
  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) =>
      a is OutlineInputBorder ? _interpolate(a, this, t) : super.lerpFrom(a, t);
  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) =>
      b is OutlineInputBorder ? _interpolate(this, b, t) : super.lerpTo(b, t);
  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0,
    double gapPercentage = 0,
    TextDirection? textDirection,
  }) {
    final recipe = insets;
    if (recipe != null) {
      final outer = borderRadius.toRRect(rect);
      final padding = recipe.paddingBox(rect, borderRadius, borderSide.width);
      canvas.save();
      canvas.clipPath(
        Path.combine(
          PathOperation.difference,
          Path()..addRect(rect.inflate(recipe.bottomOffset)),
          Path()..addRRect(outer),
        ),
      );
      canvas.drawRRect(
        outer.shift(Offset(0, recipe.bottomOffset)),
        Paint()..color = recipe.bottom,
      );
      canvas.restore();
      canvas.save();
      canvas.clipRRect(padding);
      if (gapStart != null && gapPercentage > 0) {
        final gap = Rect.fromLTWH(
          rect.left + gapStart - gapPadding,
          rect.top,
          (gapExtent + gapPadding * 2) * gapPercentage,
          4,
        );
        canvas.clipPath(
          Path.combine(
            PathOperation.difference,
            Path()..addRect(rect),
            Path()..addRect(gap),
          ),
        );
      }
      void shadow(Color color, double offset, double sigma) {
        final path = Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(rect.inflate(recipe.topBlurRadius * 2))
          ..addRRect(padding.shift(Offset(0, offset)));
        final paint = Paint()..color = color;
        if (sigma > 0) {
          paint.maskFilter = MaskFilter.blur(BlurStyle.normal, sigma);
        }
        canvas.drawPath(path, paint);
      }

      final ring = Path()
        ..fillType = PathFillType.evenOdd
        ..addRRect(padding)
        ..addRRect(padding.deflate(recipe.lineWidth));
      canvas.drawPath(ring, Paint()..color = recipe.line);
      shadow(recipe.top, recipe.topOffset, recipe.topBlurSigma);
      canvas.restore();
    }
    super.paint(
      canvas,
      rect,
      gapStart: gapStart,
      gapExtent: gapExtent,
      gapPercentage: gapPercentage,
      textDirection: textDirection,
    );
  }
}

FontWeight raftFontWeight(double weight) =>
    FontWeight.values[((weight / 100).round() - 1).clamp(0, 8)];

ThemeData raftTheme({
  bool dark = false,

  RaftThemePack? pack,

  Locale? locale,

  Locale? textLocale,
  TargetPlatform? platform,
}) {
  final t = RaftTokens.theme(dark: dark, pack: pack, textLocale: textLocale);
  RoundedRectangleBorder shape(
    double radius, {
    BorderSide side = BorderSide.none,
  }) => RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(radius),
    side: side,
  );
  final scheme = ColorScheme(
    brightness: dark ? Brightness.dark : Brightness.light,
    primary: t.primaryFill,
    onPrimary: t.colors['primary-950']!,
    primaryContainer: t.colors['primary-soft']!,
    onPrimaryContainer: t.colors['primary-strong']!,
    secondary: t.accentFill,
    onSecondary: t.colors['accent-950']!,
    secondaryContainer: t.accentSoft,
    onSecondaryContainer: t.accent,
    tertiary: t.colors['info']!,
    onTertiary: t.colors['foreground-inverse']!,
    tertiaryContainer: t.colors['info-soft']!,
    onTertiaryContainer: t.colors['info-strong']!,
    error: t.colors['danger-strong']!,
    onError: t.colors['foreground-inverse']!,
    errorContainer: t.colors['danger-soft']!,
    onErrorContainer: t.colors['danger-strong']!,
    surface: t.canvas,
    onSurface: t.ink,
    onSurfaceVariant: t.muted,
    surfaceDim: t.sidebar,
    surfaceBright: t.panel,
    surfaceContainerLowest: t.canvas,
    surfaceContainerLow: t.sidebar,
    surfaceContainer: t.panel,
    surfaceContainerHigh: t.card,
    surfaceContainerHighest: t.popover,
    outline: t.line,
    outlineVariant: t.colors['line-hairline']!,
    shadow: Colors.black,
    scrim: Colors.black.withValues(alpha: .65),
    inverseSurface: dark ? const Color(0xfff5f5f3) : const Color(0xff242422),
    onInverseSurface: dark ? const Color(0xff191815) : Colors.white,
    inversePrimary: t.accent,
    surfaceTint: Colors.transparent,
  );
  TextStyle text(
    double size,
    double line, {
    FontWeight weight = FontWeight.w400,
    bool heading = false,
    Color? color,
  }) => TextStyle(
    locale: t.textLocale,
    fontFamily: heading ? t.headingFont : t.bodyFont,
    fontFamilyFallback: t.fontFallback,
    fontSize: size,
    height: line / size,
    fontWeight: weight,
    letterSpacing: 0,
    color: color ?? t.ink,
  );
  final textTheme = TextTheme(
    displayLarge: text(
      56,
      64,
      heading: true,
      weight: FontWeight.w500,
    ).copyWith(letterSpacing: -.56),
    displayMedium: text(
      48,
      56,
      heading: true,
      weight: FontWeight.w500,
    ).copyWith(letterSpacing: -.48),
    displaySmall: text(
      40,
      48,
      heading: true,
      weight: FontWeight.w500,
    ).copyWith(letterSpacing: -.4),
    headlineLarge: text(
      32,
      40,
      heading: true,
      weight: FontWeight.w500,
    ).copyWith(letterSpacing: -.16),
    headlineMedium: text(24, 32, heading: true, weight: FontWeight.w500),
    headlineSmall: text(20, 28, heading: true, weight: FontWeight.w500),
    titleLarge: text(18, 28, heading: true, weight: FontWeight.w700),
    titleMedium: text(16, 24, heading: true, weight: FontWeight.w700),
    titleSmall: text(14, 20, heading: true, weight: FontWeight.w600),
    bodyLarge: t.fieldStyle.copyWith(fontFamilyFallback: t.fontFallback),
    bodyMedium: text(16, 24),
    bodySmall: text(12, 16, color: t.muted),
    labelLarge: text(14, 20, heading: false, weight: FontWeight.w500),
    labelMedium: text(12, 16, weight: FontWeight.w500),
    labelSmall: text(11, 16, weight: FontWeight.w500),
  );
  TextStyle? control(TextStyle? style) => style == null || locale == null
      ? style
      : RaftControlTypography.resolve(
          baseStyle: style,
          platform: platform ?? defaultTargetPlatform,
          locale: locale,
        );
  final buttonStyle = ButtonStyle(
    textStyle: WidgetStatePropertyAll(control(textTheme.labelLarge)),
    minimumSize: const WidgetStatePropertyAll(Size(32, 32)),
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 12)),
    tapTargetSize: MaterialTapTargetSize.padded,
    shape: WidgetStatePropertyAll(shape(6)),
    side: WidgetStatePropertyAll(BorderSide(color: t.line, width: t.border)),
    elevation: const WidgetStatePropertyAll(0),
    animationDuration: const Duration(milliseconds: 100),
    overlayColor: WidgetStatePropertyAll(
      t.colors['fill-strong']!.withValues(alpha: .3),
    ),
    foregroundColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.disabled)
          ? t.ink.withValues(alpha: .4)
          : t.ink,
    ),
  );
  OutlineInputBorder fieldBorder(Color color, [double? width]) =>
      RaftFieldBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: color, width: width ?? 1.5),
      );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: t.canvas,
    canvasColor: t.panel,
    fontFamily: t.bodyFont,
    fontFamilyFallback: t.fontFallback,
    textTheme: textTheme,
    extensions: [t],
    dividerColor: t.line,
    visualDensity: VisualDensity.standard,
    splashFactory: NoSplash.splashFactory,
    iconTheme: IconThemeData(color: t.strong, size: 18),
    appBarTheme: AppBarTheme(
      backgroundColor: t.canvas,
      foregroundColor: t.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: textTheme.titleLarge,
    ),
    drawerTheme: DrawerThemeData(
      backgroundColor: t.sidebar,
      shape: shape(0),
      elevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: WidgetStateColor.resolveWith(
        (states) =>
            RaftFieldRecipe(t)
                .fill(disabled: states.contains(WidgetState.disabled)),
      ),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      hintStyle: WidgetStateTextStyle.resolveWith(
        (states) => t.fieldStyle.copyWith(
          color: RaftFieldRecipe(t)
              .placeholder(disabled: states.contains(WidgetState.disabled)),
        ),
      ),
      labelStyle: textTheme.bodySmall,
      floatingLabelStyle: textTheme.bodySmall,
      errorStyle: textTheme.bodySmall!.copyWith(color: scheme.error),
      helperStyle: textTheme.bodySmall,
      border: fieldBorder(RaftFieldRecipe(t).border()),
      enabledBorder: fieldBorder(RaftFieldRecipe(t).border()),
      disabledBorder: fieldBorder(RaftFieldRecipe(t).border(disabled: true)),
      focusedBorder: fieldBorder(RaftFieldRecipe(t).border()),
      errorBorder: fieldBorder(t.colors['danger-strong']!),
      focusedErrorBorder: fieldBorder(t.colors['danger-strong']!),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: buttonStyle.copyWith(
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => t.accentFill.withValues(
            alpha: s.contains(WidgetState.disabled) ? .4 : 1,
          ),
        ),
        foregroundColor: WidgetStatePropertyAll(t.colors['accent-950']!),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: buttonStyle.copyWith(
        backgroundColor: WidgetStatePropertyAll(t.panel),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: buttonStyle.copyWith(
        backgroundColor: WidgetStatePropertyAll(Colors.transparent),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: buttonStyle.copyWith(
        side: const WidgetStatePropertyAll(BorderSide.none),
        backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
        foregroundColor: WidgetStatePropertyAll(t.strong),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 8),
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: buttonStyle.copyWith(
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        iconSize: const WidgetStatePropertyAll(18),
        shape: WidgetStatePropertyAll(shape(6)),
        side: const WidgetStatePropertyAll(BorderSide.none),
        backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
    ),
    listTileTheme: ListTileThemeData(
      shape: shape(6),
      selectedTileColor: t.card,
      textColor: t.ink,
      iconColor: t.colors['foreground-icon']!,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      horizontalTitleGap: 6,
      minLeadingWidth: 18,
      titleTextStyle: textTheme.bodyMedium,
      subtitleTextStyle: textTheme.bodySmall,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: t.popover,
      surfaceTintColor: Colors.transparent,
      shape: shape(
        8,
        side: BorderSide(color: t.line, width: t.border),
      ),
      titleTextStyle: text(14, 20, heading: true, weight: FontWeight.w500),
      contentTextStyle: textTheme.bodyMedium,
      elevation: 0,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: t.popover,
      surfaceTintColor: Colors.transparent,
      elevation: 3,
      shape: shape(
        6,
        side: BorderSide(color: t.line, width: t.border),
      ),
      textStyle: control(textTheme.bodyMedium),
      menuPadding: const EdgeInsets.all(4),
    ),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(t.popover),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(0),
        padding: const WidgetStatePropertyAll(EdgeInsets.all(4)),
        shape: WidgetStatePropertyAll(
          shape(
            6,
            side: BorderSide(color: t.line, width: t.border),
          ),
        ),
      ),
    ),
    menuButtonTheme: MenuButtonThemeData(
      style: buttonStyle.copyWith(
        alignment: Alignment.centerLeft,
        backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
        side: const WidgetStatePropertyAll(BorderSide.none),
      ),
    ),
    dropdownMenuTheme: DropdownMenuThemeData(
      textStyle: t.fieldStyle,
      menuStyle: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(t.popover),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        shape: WidgetStatePropertyAll(
          shape(
            6,
            side: BorderSide(color: t.line, width: t.border),
          ),
        ),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: t.panel,
      selectedColor: t.accentSoft,
      labelStyle: control(textTheme.labelMedium),
      side: BorderSide(color: t.line, width: .5),
      shape: shape(4),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      showCheckmark: false,
    ),
    checkboxTheme: CheckboxThemeData(
      shape: shape(2),
      side: BorderSide(color: t.line, width: 1),
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? t.primaryFill : t.panel,
      ),
      checkColor: WidgetStatePropertyAll(t.strong),
      materialTapTargetSize: MaterialTapTargetSize.padded,
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStatePropertyAll(t.strong),
      materialTapTargetSize: MaterialTapTargetSize.padded,
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? t.primaryFill
            : t.colors['fill-strong']!,
      ),
      thumbColor: WidgetStatePropertyAll(t.panel),
      trackOutlineColor: WidgetStatePropertyAll(t.line),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: buttonStyle.copyWith(
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? t.panel
              : t.colors['fill-muted']!,
        ),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: t.canvas,
      surfaceTintColor: Colors.transparent,
      indicatorColor: t.card,
      elevation: 0,
      iconTheme: WidgetStatePropertyAll(IconThemeData(size: 18, color: t.ink)),
      labelTextStyle: WidgetStatePropertyAll(control(textTheme.labelMedium)),
    ),
    tooltipTheme: TooltipThemeData(
      waitDuration: const Duration(milliseconds: 600),
      decoration: BoxDecoration(
        color: scheme.inverseSurface,
        borderRadius: BorderRadius.circular(4),
      ),
      textStyle: textTheme.bodySmall!.copyWith(color: scheme.onInverseSurface),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      showCloseIcon: true,
      closeIconColor: scheme.onInverseSurface,
      shape: shape(6),
      backgroundColor: scheme.inverseSurface,
      contentTextStyle: textTheme.bodyMedium!.copyWith(
        color: scheme.onInverseSurface,
      ),
    ),
    dividerTheme: DividerThemeData(color: t.line, thickness: 1, space: 1),
  );
}

const raftCssTextHeightBehavior = TextHeightBehavior(
  leadingDistribution: TextLeadingDistribution.even,
);
