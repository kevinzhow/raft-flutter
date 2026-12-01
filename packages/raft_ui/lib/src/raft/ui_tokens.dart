import 'package:flutter/material.dart';

import '../theme.dart'
    show RaftTokens, raftCssTextHeightBehavior, raftFontWeight;
import '../tokens/tokens.dart';

@immutable
class RaftUiColors {
  const RaftUiColors._(this.dark, this._colors);

  static const RaftUiColors light = RaftUiColors._(false, RaftLight.colors);
  static const RaftUiColors darkMode = RaftUiColors._(true, RaftDark.colors);

  static RaftUiColors of(bool dark) => dark ? darkMode : light;

  /// generated 0.7.1 statics. This is what lets a theme reach the ported core
  factory RaftUiColors.fromMap(bool dark, Map<String, Color> colors) =>
      RaftUiColors._(dark, colors);

  @override
  bool operator ==(Object other) =>
      other is RaftUiColors &&
      other.dark == dark &&
      identical(other._colors, _colors);

  @override
  int get hashCode => Object.hash(dark, identityHashCode(_colors));

  final bool dark;
  final Map<String, Color> _colors;

  Color operator [](String token) =>
      _colors[token] ??
      (throw ArgumentError.value(
        token,
        'token',
        'unknown raft-ui 0.7.1 colour token',
      ));

  Color get foreground => this['foreground'];
  Color get foregroundMuted => this['foreground-muted'];
  Color get foregroundHint => this['foreground-hint'];
  Color get foregroundDisabled => this['foreground-disabled'];
  Color get foregroundOnFrame => this['foreground-on-frame'];
  Color get layerCanvas => this['layer-canvas'];
  Color get layerCard => this['layer-card'];
  Color get layerFrame => this['layer-frame'];
  Color get layerSidebar => this['layer-sidebar'];
  Color get fillMuted => this['fill-muted'];

  Color get fillPressed => _colors['fill-pressed'] ?? this['fill-medium'];
  Color get fillFramePressed =>
      _colors['fill-frame-pressed'] ?? this['fill-frame-medium'];
  Color get lineStrong => this['line-strong'];
  Color get lineHairline => this['line-hairline'];
  Color get lineSeam => this['line-seam'];
  Color get lineField => this['line-field'];
  Color get stickerInk => this['sticker-ink'];
  Color get stickerPaper => this['sticker-paper'];
  Color get stickerEdge => this['sticker-edge'];
  Color get stickerPressed =>
      _colors['sticker-pressed'] ?? this['sticker-medium'];
  Color get brand => this['brand-400'];
  Color get attention => this['attention-400'];
  Color get info => this['info'];
  Color get success => this['success'];
  Color get warning => this['warning'];
  Color get danger => this['danger'];
  Color get dangerStrong => this['danger-strong'];
  Color get inactive => this['inactive'];

  Color presence(String name) => this['presence-$name'];

  RaftShadow get focusRing => dark ? RaftDark.focusRing : RaftLight.focusRing;
}

Color raftChromeBlend(Color source, Color backdrop) {
  final a = (source.a * 255).round();
  int channel(double s, double d) {
    final premultiplied = (s * 255 * a / 255).round();
    return premultiplied + (d * 255 * (255 - a) / 255).floor();
  }

  return Color.from(
    alpha: 1,
    red: channel(source.r, backdrop.r) / 255,
    green: channel(source.g, backdrop.g) / 255,
    blue: channel(source.b, backdrop.b) / 255,
  );
}

final Expando<RaftUiColors> _uiCache = Expando<RaftUiColors>('RaftUiColors');

RaftTypeStyle _desktopOf(RaftTypeStyle style) {
  for (final entry in RaftTypeScale.byName.entries) {
    if (identical(entry.value, style)) {
      return RaftDesktopTypeScale.byName[entry.key] ?? style;
    }
  }
  return style;
}

extension RaftTokensUi on RaftTokens {
  RaftUiColors get ui => _uiCache[this] ??= RaftUiColors.fromMap(dark, colors);

  TextStyle get monoFace =>
      TextStyle(fontFamily: monoFont, fontFamilyFallback: const ['monospace']);

  TextStyle scale(
    RaftTypeStyle style, {
    FontWeight? weight,
    Color? color,
    bool mono = false,
    double? trackingEm,
  }) {
    if (desktop) style = _desktopOf(style);
    final w =
        weight ??
        (style.fontWeight == null
            ? FontWeight.w400
            : raftFontWeight(style.fontWeight!.toDouble()));
    final tracking = trackingEm ?? style.letterSpacingEm ?? 0;
    return TextStyle(
      locale: textLocale,
      fontFamily: mono ? monoFont : bodyFont,
      fontFamilyFallback: mono ? const ['monospace'] : fontFallback,
      fontSize: style.fontSize,
      height: style.height,
      fontWeight: w,
      letterSpacing: tracking * style.fontSize,
      leadingDistribution: raftCssTextHeightBehavior.leadingDistribution,
      color: color ?? ui.foreground,
    );
  }
}
