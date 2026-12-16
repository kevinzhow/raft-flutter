// GENERATED — do not edit. Regenerate with `tool/gen-tokens`.
// Source: raft-ui-0.118.0/tokens.json, raft-ui-0.118.0/styles.css (@botiverse/raft-ui 0.118.0, MIT)
// dart format off
// ignore_for_file: constant_identifier_names, lines_longer_than_80_chars

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';

import 'shadows.g.dart';

/// Every raft-ui 0.118.0 token resolved for the light mode (`tokens.json`).
///
/// Keys are the official CSS names without `--` (`layer-canvas`), not the 0.5.52 names;
/// see [RaftDeprecatedTokenNames]. Opaque colours use the Chromium-exact oklch conversion
/// of `tool/gen-tokens` (docs/design-tokens.md). Translucent colours keep the authored
/// alpha exactly and are not yet fitted to a Chrome oracle. [RaftTokenSet] maps it onto
/// the legacy field names. Tokens code reads by name also have a field (`RAFT_NAMED`).
abstract final class RaftLight {
  static const Color layerCanvas = Color(0xffffffff);
  static const Color layerCard = Color(0xffffffff);
  static const Color fillCellHover = Color.fromRGBO(20, 17, 17, 0.04);
  static const Color fillCellSelected = Color(0xffd7f2fe);
  static const Color lineHairline = Color.fromRGBO(20, 17, 17, 0.149);
  static const Color attention400 = Color(0xffff99c3);
  static const Color danger = Color(0xfff97264);
  static const Color dangerForeground = Color(0xff141111);
  static const double fadeEdge = 24;
  static const double controlHeight = 44;
  static const double controlHeightSmall = 32;
  static const double controlRadius = 10;
  static const double headerHeight = 56;
  static const double headerAir = 6;
  static const double barButtonSize = 44;
  static const double barButtonRadius = 10;
  static const RaftShadow elevationFloat = RaftShadow([
    RaftCssShadow(inset: false, offset: Offset(0.0, 1.0), blur: 0.0, spread: 0.0, color: Color.fromRGBO(20, 17, 17, 0.039)),
    RaftCssShadow(inset: false, offset: Offset(0.0, 12.0), blur: 32.0, spread: -12.0, color: Color.fromRGBO(20, 17, 17, 0.322)),
  ]);
  static const RaftShadow elevationSticker = RaftShadow([
    RaftCssShadow(inset: false, offset: Offset(4.0, 4.0), blur: 0.0, spread: 0.0, color: Color(0xff141111)),
  ]);
  static const RaftShadow focusRing = RaftShadow([
    RaftCssShadow(inset: false, offset: Offset(0.0, 0.0), blur: 0.0, spread: 2.0, color: Color(0xffffffff)),
    RaftCssShadow(inset: false, offset: Offset(0.0, 0.0), blur: 0.0, spread: 4.0, color: Color(0xff141111)),
  ]);

  static const Map<String, Duration> durations = {
    'motion-drag-settle-duration': Duration(microseconds: 160000),
  };
  static const Map<String, Cubic> easings = {
    'motion-drag-settle-easing': Cubic(0.25, 1.0, 0.5, 1.0),
  };
  /// Every colour keyed by its CSS custom-property name (without `--`).
  static const Map<String, Color> colors = {
    'palette-yellow-50': Color(0xfffff9ed),
    'palette-yellow-100': Color(0xfffff6e3),
    'palette-yellow-200': Color(0xffffe9b9),
    'palette-yellow-300': Color(0xffffdf91),
    'palette-yellow-400': Color(0xffffd441),
    'palette-yellow-500': Color(0xffd3ad03),
    'palette-yellow-600': Color(0xffa78802),
    'palette-yellow-700': Color(0xff7a6300),
    'palette-yellow-800': Color(0xff534300),
    'palette-yellow-900': Color(0xff2d2300),
    'palette-yellow-950': Color(0xff1c1500),
    'palette-lavender-50': Color(0xfff7f6fc),
    'palette-lavender-100': Color(0xffefecf9),
    'palette-lavender-200': Color(0xffdcd7f2),
    'palette-lavender-300': Color(0xffccc4ec),
    'palette-lavender-400': Color(0xffbbafe6),
    'palette-lavender-500': Color(0xff9d8ada),
    'palette-lavender-600': Color(0xff7f62cb),
    'palette-lavender-700': Color(0xff6341b0),
    'palette-lavender-800': Color(0xff442b7c),
    'palette-lavender-900': Color(0xff251548),
    'palette-lavender-950': Color(0xff170c31),
    'palette-pink-50': Color(0xfffff0f4),
    'palette-pink-100': Color(0xffffe1e8),
    'palette-pink-200': Color(0xfffec1d2),
    'palette-pink-300': Color(0xfffea0bc),
    'palette-pink-400': Color(0xfffe7da8),
    'palette-pink-500': Color(0xfffe2f8b),
    'palette-pink-600': Color(0xffd4086f),
    'palette-pink-700': Color(0xff9f0551),
    'palette-pink-800': Color(0xff700238),
    'palette-pink-900': Color(0xff42011e),
    'palette-pink-950': Color(0xff2f0014),
    'palette-cyan-50': Color(0xffecf9ff),
    'palette-cyan-100': Color(0xffd7f2fe),
    'palette-cyan-200': Color(0xffa9e6fe),
    'palette-cyan-300': Color(0xff68dafd),
    'palette-cyan-400': Color(0xff28ccf3),
    'palette-cyan-500': Color(0xff1ea6c6),
    'palette-cyan-600': Color(0xff15849f),
    'palette-cyan-700': Color(0xff0e6276),
    'palette-cyan-800': Color(0xff06414f),
    'palette-cyan-900': Color(0xff02252f),
    'palette-cyan-950': Color(0xff01161c),
    'palette-orange-50': Color(0xfffef5f1),
    'palette-orange-100': Color(0xfffde6de),
    'palette-orange-200': Color(0xfffbd1c0),
    'palette-orange-300': Color(0xfff9b899),
    'palette-orange-400': Color(0xfff8a16f),
    'palette-orange-500': Color(0xffdd7e34),
    'palette-orange-600': Color(0xffad6127),
    'palette-orange-700': Color(0xff83481a),
    'palette-orange-800': Color(0xff5b310f),
    'palette-orange-900': Color(0xff331905),
    'palette-orange-950': Color(0xff220e02),
    'palette-lime-50': Color(0xfff1fde9),
    'palette-lime-100': Color(0xffdcfac1),
    'palette-lime-200': Color(0xffc0f588),
    'palette-lime-300': Color(0xffb4e67f),
    'palette-lime-400': Color(0xffa9d877),
    'palette-lime-500': Color(0xff8ab261),
    'palette-lime-600': Color(0xff6b8b4a),
    'palette-lime-700': Color(0xff506836),
    'palette-lime-800': Color(0xff344522),
    'palette-lime-900': Color(0xff1c2711),
    'palette-lime-950': Color(0xff101808),
    'palette-red-50': Color(0xfffef1f0),
    'palette-red-100': Color(0xfffddedd),
    'palette-red-200': Color(0xfffbbdb9),
    'palette-red-300': Color(0xfffa9991),
    'palette-red-400': Color(0xfff97264),
    'palette-red-500': Color(0xffeb4423),
    'palette-red-600': Color(0xffbb3419),
    'palette-red-700': Color(0xff8e2510),
    'palette-red-800': Color(0xff621708),
    'palette-red-900': Color(0xff3e0b03),
    'palette-red-950': Color(0xff280501),
    'palette-stone-50': Color(0xfff7f6f5),
    'palette-stone-100': Color(0xffefedeb),
    'palette-stone-200': Color(0xffe0dcd7),
    'palette-stone-300': Color(0xffd2cbc2),
    'palette-stone-400': Color(0xffc0b9b1),
    'palette-stone-500': Color(0xff9d9891),
    'palette-stone-600': Color(0xff7b7671),
    'palette-stone-700': Color(0xff5d5955),
    'palette-stone-800': Color(0xff3e3b38),
    'palette-stone-900': Color(0xff23211f),
    'palette-stone-950': Color(0xff141312),
    'palette-cream-50': Color(0xfffffdf9),
    'palette-cream-100': Color(0xfffffcf5),
    'palette-cream-200': Color(0xfffffaef),
    'palette-cream-300': Color(0xfff9eccf),
    'palette-cream-400': Color(0xffebd38f),
    'palette-cream-500': Color(0xffd2b100),
    'palette-cream-600': Color(0xffa78c00),
    'palette-cream-700': Color(0xff7c6800),
    'palette-cream-800': Color(0xff554500),
    'palette-cream-900': Color(0xff312700),
    'palette-cream-950': Color(0xff191300),
    'foreground': Color(0xff141111),
    'foreground-muted': Color.fromRGBO(20, 17, 17, 0.678),
    'foreground-hint': Color.fromRGBO(20, 17, 17, 0.62),
    'foreground-disabled': Color.fromRGBO(20, 17, 17, 0.302),
    'foreground-inverse': Color(0xffffffff),
    'foreground-on-hud': Color(0xfff3f3f5),
    'foreground-on-hud-muted': Color.fromRGBO(243, 243, 245, 0.7),
    'foreground-on-frame': Color(0xff141111),
    'foreground-on-frame-muted': Color(0xff564919),
    'foreground-on-frame-active': Color(0xff141111),
    'foreground-link': Color(0xff184f95),
    'foreground-active': Color(0xff141111),
    'foreground-hover': Color(0xff141111),
    'layer-canvas': layerCanvas,
    'layer-sidebar': Color(0xfffffaef),
    'layer-popover': Color(0xffffffff),
    'layer-backdrop': Color.fromRGBO(0, 0, 0, 0.651),
    'layer-backdrop-nested': Color.fromRGBO(0, 0, 0, 0.4),
    'layer-veil': Color.fromRGBO(255, 255, 255, 0.8),
    'layer-card': layerCard,
    'layer-hud': Color(0xff252429),
    'layer-frame': Color(0xffffd440),
    'layer-frame-active': Color(0xffffffff),
    'layer-code': Color(0xffffffff),
    'fill-muted': Color(0xfff3f3f3),
    'fill-strong': Color(0xffeaeaea),
    'fill-subtle': Color.fromRGBO(20, 17, 17, 0.04),
    'fill-medium': Color.fromRGBO(20, 17, 17, 0.078),
    'fill-frame-medium': Color.fromRGBO(20, 17, 17, 0.1),
    'fill-cell-hover': fillCellHover,
    'fill-cell-press': Color.fromRGBO(20, 17, 17, 0.078),
    'fill-cell-selected': fillCellSelected,
    'line-strong': Color(0xff141111),
    'line-seam': Color.fromRGBO(20, 17, 17, 0.451),
    'line-hairline': lineHairline,
    'line-frame-active': Color(0xff141111),
    'line-field': Color(0xff141111),
    'line-field-hover': Color(0xff141111),
    'ink': Color(0xff141111),
    'ink-2': Color.fromRGBO(20, 17, 17, 0.02),
    'ink-4': Color.fromRGBO(20, 17, 17, 0.04),
    'ink-6': Color.fromRGBO(20, 17, 17, 0.06),
    'ink-8': Color.fromRGBO(20, 17, 17, 0.08),
    'ink-10': Color.fromRGBO(20, 17, 17, 0.1),
    'ink-16': Color.fromRGBO(20, 17, 17, 0.16),
    'ink-20': Color.fromRGBO(20, 17, 17, 0.2),
    'ink-30': Color.fromRGBO(20, 17, 17, 0.3),
    'ink-40': Color.fromRGBO(20, 17, 17, 0.4),
    'brand-50': Color(0xfffff9ed),
    'brand-100': Color(0xfffff6e3),
    'brand-200': Color(0xffffe9b9),
    'brand-300': Color(0xffffdf91),
    'brand-400': Color(0xffffd440),
    'brand-500': Color(0xffd3ad03),
    'brand-600': Color(0xffa78802),
    'brand-700': Color(0xff7a6300),
    'brand-800': Color(0xff534300),
    'brand-900': Color(0xff2d2300),
    'brand-950': Color(0xff1c1500),
    'brand-strong': Color(0xff564919),
    'brand-soft': Color(0xfffff0bd),
    'brand-edge': Color(0xff141111),
    'brand-glow': Color(0xffffd440),
    'brand-hover': Color(0xffe7c13b),
    'brand-active': Color(0xffe7c13b),
    'you': Color(0xffffd440),
    'selected': Color(0xffffd440),
    'attention-50': Color(0xfffff0f4),
    'attention-100': Color(0xffffe1e8),
    'attention-200': Color(0xfffec1d2),
    'attention-300': Color(0xfffea0bc),
    'attention-400': attention400,
    'attention-500': Color(0xfffe7da8),
    'attention-600': Color(0xffd4086f),
    'attention-700': Color(0xff9f0551),
    'attention-800': Color(0xff700238),
    'attention-900': Color(0xff42011e),
    'attention-950': Color(0xff2f0014),
    'attention-strong': Color(0xffc00064),
    'attention-soft': Color(0xffffd6e2),
    'attention-hover': Color(0xffe78bb1),
    'attention-active': Color(0xffe78bb1),
    'info': Color(0xff27ccf3),
    'info-strong': Color(0xff06414f),
    'info-muted': Color(0xffa9e6fe),
    'info-soft': Color(0xffd7f2fe),
    'info-hover': Color(0xff25b9dc),
    'info-active': Color(0xff25b9dc),
    'success': Color(0xffa9d877),
    'success-foreground': Color(0xff141111),
    'success-strong': Color(0xff344522),
    'success-muted': Color(0xffc0f588),
    'success-soft': Color(0xffdcfac1),
    'warning': Color(0xfff8a16f),
    'warning-foreground': Color(0xff141111),
    'warning-strong': Color(0xff5b310f),
    'warning-muted': Color(0xffffd39d),
    'warning-soft': Color(0xffffe7cb),
    'warning-graphic': Color(0xffd66919),
    'warning-hover': Color(0xffe19366),
    'warning-active': Color(0xffe19366),
    'danger': danger,
    'danger-foreground': dangerForeground,
    'danger-strong': Color(0xffb5321a),
    'danger-muted': Color(0xfffbbdb9),
    'danger-soft': Color(0xfffddedd),
    'danger-hover': Color(0xffe2685c),
    'danger-active': Color(0xffe2685c),
    'inactive': Color(0xffc0b9b1),
    'inactive-foreground': Color(0xff141111),
    'inactive-soft': Color(0xffe0dcd7),
    'task-status-todo': Color(0xfff8a16f),
    'task-status-todo-soft': Color(0xfffde6de),
    'task-status-todo-strong': Color(0xff5b310f),
    'task-status-in-progress': Color(0xff27ccf3),
    'task-status-in-progress-soft': Color(0xffd7f2fe),
    'task-status-in-progress-strong': Color(0xff06414f),
    'task-status-in-review': Color(0xffbbafe6),
    'task-status-in-review-soft': Color(0xffefecf9),
    'task-status-in-review-strong': Color(0xff442b7c),
    'task-status-done': Color(0xffa9d877),
    'task-status-done-soft': Color(0xffdcfac1),
    'task-status-done-strong': Color(0xff344522),
    'task-status-closed': Color(0xffc0b9b1),
    'task-status-closed-soft': Color(0xffe0dcd7),
    'task-status-closed-strong': Color(0xff3e3b38),
    'selection': Color(0xffffe698),
    'selection-dark': Color.fromRGBO(255, 212, 64, 0.22),
    'selection-foreground': Color(0xff141111),
    'selection-brand': Color(0xffffe698),
    'sticker-ink': Color(0xff141111),
    'sticker-paper': Color(0xffffffff),
    'sticker-edge': Color(0x00141111),
    'sticker-medium': Color.fromRGBO(20, 17, 17, 0.1),
    'sticker-ink-medium': Color.fromRGBO(255, 255, 255, 0.06),
    'presence-online': Color(0xffa9d877),
    'presence-busy': Color(0xffffd440),
    'presence-busy-soft': Color(0xfffff0bd),
    'presence-error': Color(0xfff8a16f),
    'presence-offline': Color(0xffc0b9b1),
    'presence-external': Color(0xff27ccf3),
    'read-mark': Color(0xff506836),
  };

  /// Every shadow (`elevation-*`, `focus-ring`) keyed by CSS name.
  static const Map<String, RaftShadow> shadows = {
    'elevation-float': elevationFloat,
    'elevation-sticker': elevationSticker,
    'focus-ring': focusRing,
  };

  /// Every dimension / font-weight token keyed by CSS name (px or CSS weight).
  static const Map<String, double> metrics = {
    'fade-edge': fadeEdge,
    'fade-content': 48,
    'field-font-size': 16,
    'field-line-height': 24,
    'field-gap': 12,
    'card-title-font-size': 16,
    'card-title-line-height': 24,
    'control-height': controlHeight,
    'control-height-small': controlHeightSmall,
    'control-height-compact': 22,
    'control-radius-compact': 6,
    'control-height-cta': 52,
    'control-icon-size': 22,
    'control-hit-inset': 0,
    'control-embedded-inset': 6,
    'control-embedded-size': 32,
    'control-air': 6,
    'control-radius': controlRadius,
    'header-height': headerHeight,
    'header-air': headerAir,
    'header-height-short': 48,
    'bar-button-size': barButtonSize,
    'bar-button-radius': barButtonRadius,
    'bar-icon-size': 22,
    'row-action-size': 28,
    'frame-item-height': 36,
    'switch-width': 50,
    'switch-height': 30,
    'row-height': 38,
    'option-height': 36,
    'popup-list-min-height': 188,
    'settings-row-inset': 12,
    'list-row-min-height': 56,
    'list-row-inset': 8,
    'list-toolbar-air': 8,
    'list-toolbar-height': 49,
    'avatar-column-size': 35,
    'avatar-column-gap': 12,
    'section-gap': 32,
    'page-top': 16,
    'page-inset': 16,
    'rail-width': 57,
    'rail-item': 40,
    'rail-width-short': 49,
    'rail-item-short': 36,
    'mobile-nav-height': 52,
    'mobile-nav-inset-bottom-min': 8,
    'timeline-gap-message': 16,
    'timeline-gap-section': 24,
    'timeline-row-inset': 4,
    'field-font-weight': 400,
    'card-title-font-weight': 600,
    'opacity-dimmed': 0.6,
  };
}

/// Every raft-ui 0.118.0 token resolved for the dark mode (`tokens.json`).
///
/// Keys are the official CSS names without `--` (`layer-canvas`), not the 0.5.52 names;
/// see [RaftDeprecatedTokenNames]. Opaque colours use the Chromium-exact oklch conversion
/// of `tool/gen-tokens` (docs/design-tokens.md). Translucent colours keep the authored
/// alpha exactly and are not yet fitted to a Chrome oracle. [RaftTokenSet] maps it onto
/// the legacy field names. Tokens code reads by name also have a field (`RAFT_NAMED`).
abstract final class RaftDark {
  static const Color layerCanvas = Color(0xff1b1b19);
  static const Color layerCard = Color(0xff242422);
  static const Color fillCellHover = Color.fromRGBO(250, 250, 247, 0.075);
  static const Color fillCellSelected = Color.fromRGBO(0, 95, 122, 0.38);
  static const Color lineHairline = Color.fromRGBO(250, 250, 247, 0.102);
  static const Color attention400 = Color(0xffff99c3);
  static const Color danger = Color(0xfff97264);
  static const Color dangerForeground = Color(0xff141111);
  static const double fadeEdge = 24;
  static const double controlHeight = 44;
  static const double controlHeightSmall = 32;
  static const double controlRadius = 10;
  static const double headerHeight = 56;
  static const double headerAir = 6;
  static const double barButtonSize = 44;
  static const double barButtonRadius = 10;
  static const RaftShadow elevationFloat = RaftShadow([
    RaftCssShadow(inset: false, offset: Offset(0.0, 0.0), blur: 0.0, spread: 1.0, color: Color.fromRGBO(250, 250, 247, 0.078)),
    RaftCssShadow(inset: false, offset: Offset(0.0, 16.0), blur: 40.0, spread: -12.0, color: Color.fromRGBO(0, 0, 0, 0.8)),
  ]);
  static const RaftShadow elevationSticker = RaftShadow([
    RaftCssShadow(inset: false, offset: Offset(4.0, 4.0), blur: 0.0, spread: 0.0, color: Color(0xff000000)),
  ]);
  static const RaftShadow focusRing = RaftShadow([
    RaftCssShadow(inset: false, offset: Offset(0.0, 0.0), blur: 0.0, spread: 2.0, color: Color(0xff1b1b19)),
    RaftCssShadow(inset: false, offset: Offset(0.0, 0.0), blur: 0.0, spread: 4.0, color: Color(0xffe5e5e2)),
  ]);

  static const Map<String, Duration> durations = {
    'motion-drag-settle-duration': Duration(microseconds: 160000),
  };
  static const Map<String, Cubic> easings = {
    'motion-drag-settle-easing': Cubic(0.25, 1.0, 0.5, 1.0),
  };
  /// Every colour keyed by its CSS custom-property name (without `--`).
  static const Map<String, Color> colors = {
    'palette-yellow-50': Color(0xfffff9ed),
    'palette-yellow-100': Color(0xfffff6e3),
    'palette-yellow-200': Color(0xffffe9b9),
    'palette-yellow-300': Color(0xffffdf91),
    'palette-yellow-400': Color(0xffffd441),
    'palette-yellow-500': Color(0xffd3ad03),
    'palette-yellow-600': Color(0xffa78802),
    'palette-yellow-700': Color(0xff7a6300),
    'palette-yellow-800': Color(0xff534300),
    'palette-yellow-900': Color(0xff2d2300),
    'palette-yellow-950': Color(0xff1c1500),
    'palette-lavender-50': Color(0xfff7f6fc),
    'palette-lavender-100': Color(0xffefecf9),
    'palette-lavender-200': Color(0xffdcd7f2),
    'palette-lavender-300': Color(0xffccc4ec),
    'palette-lavender-400': Color(0xffbbafe6),
    'palette-lavender-500': Color(0xff9d8ada),
    'palette-lavender-600': Color(0xff7f62cb),
    'palette-lavender-700': Color(0xff6341b0),
    'palette-lavender-800': Color(0xff442b7c),
    'palette-lavender-900': Color(0xff251548),
    'palette-lavender-950': Color(0xff170c31),
    'palette-pink-50': Color(0xfffff0f4),
    'palette-pink-100': Color(0xffffe1e8),
    'palette-pink-200': Color(0xfffec1d2),
    'palette-pink-300': Color(0xfffea0bc),
    'palette-pink-400': Color(0xfffe7da8),
    'palette-pink-500': Color(0xfffe2f8b),
    'palette-pink-600': Color(0xffd4086f),
    'palette-pink-700': Color(0xff9f0551),
    'palette-pink-800': Color(0xff700238),
    'palette-pink-900': Color(0xff42011e),
    'palette-pink-950': Color(0xff2f0014),
    'palette-cyan-50': Color(0xffecf9ff),
    'palette-cyan-100': Color(0xffd7f2fe),
    'palette-cyan-200': Color(0xffa9e6fe),
    'palette-cyan-300': Color(0xff68dafd),
    'palette-cyan-400': Color(0xff28ccf3),
    'palette-cyan-500': Color(0xff1ea6c6),
    'palette-cyan-600': Color(0xff15849f),
    'palette-cyan-700': Color(0xff0e6276),
    'palette-cyan-800': Color(0xff06414f),
    'palette-cyan-900': Color(0xff02252f),
    'palette-cyan-950': Color(0xff01161c),
    'palette-orange-50': Color(0xfffef5f1),
    'palette-orange-100': Color(0xfffde6de),
    'palette-orange-200': Color(0xfffbd1c0),
    'palette-orange-300': Color(0xfff9b899),
    'palette-orange-400': Color(0xfff8a16f),
    'palette-orange-500': Color(0xffdd7e34),
    'palette-orange-600': Color(0xffad6127),
    'palette-orange-700': Color(0xff83481a),
    'palette-orange-800': Color(0xff5b310f),
    'palette-orange-900': Color(0xff331905),
    'palette-orange-950': Color(0xff220e02),
    'palette-lime-50': Color(0xfff1fde9),
    'palette-lime-100': Color(0xffdcfac1),
    'palette-lime-200': Color(0xffc0f588),
    'palette-lime-300': Color(0xffb4e67f),
    'palette-lime-400': Color(0xffa9d877),
    'palette-lime-500': Color(0xff8ab261),
    'palette-lime-600': Color(0xff6b8b4a),
    'palette-lime-700': Color(0xff506836),
    'palette-lime-800': Color(0xff344522),
    'palette-lime-900': Color(0xff1c2711),
    'palette-lime-950': Color(0xff101808),
    'palette-red-50': Color(0xfffef1f0),
    'palette-red-100': Color(0xfffddedd),
    'palette-red-200': Color(0xfffbbdb9),
    'palette-red-300': Color(0xfffa9991),
    'palette-red-400': Color(0xfff97264),
    'palette-red-500': Color(0xffeb4423),
    'palette-red-600': Color(0xffbb3419),
    'palette-red-700': Color(0xff8e2510),
    'palette-red-800': Color(0xff621708),
    'palette-red-900': Color(0xff3e0b03),
    'palette-red-950': Color(0xff280501),
    'palette-stone-50': Color(0xfff7f6f5),
    'palette-stone-100': Color(0xffefedeb),
    'palette-stone-200': Color(0xffe0dcd7),
    'palette-stone-300': Color(0xffd2cbc2),
    'palette-stone-400': Color(0xffc0b9b1),
    'palette-stone-500': Color(0xff9d9891),
    'palette-stone-600': Color(0xff7b7671),
    'palette-stone-700': Color(0xff5d5955),
    'palette-stone-800': Color(0xff3e3b38),
    'palette-stone-900': Color(0xff23211f),
    'palette-stone-950': Color(0xff141312),
    'palette-cream-50': Color(0xfffffdf9),
    'palette-cream-100': Color(0xfffffcf5),
    'palette-cream-200': Color(0xfffffaef),
    'palette-cream-300': Color(0xfff9eccf),
    'palette-cream-400': Color(0xffebd38f),
    'palette-cream-500': Color(0xffd2b100),
    'palette-cream-600': Color(0xffa78c00),
    'palette-cream-700': Color(0xff7c6800),
    'palette-cream-800': Color(0xff554500),
    'palette-cream-900': Color(0xff312700),
    'palette-cream-950': Color(0xff191300),
    'foreground': Color(0xffe5e5e2),
    'foreground-muted': Color(0xffc4c4c1),
    'foreground-hint': Color(0xff9e9e9b),
    'foreground-disabled': Color(0xff636360),
    'foreground-inverse': Color(0xff1b1b19),
    'foreground-on-hud': Color(0xffe5e5e2),
    'foreground-on-hud-muted': Color(0xffc4c4c1),
    'foreground-on-frame': Color(0xffe5e5e2),
    'foreground-on-frame-muted': Color(0xff9e9e9b),
    'foreground-on-frame-active': Color(0xff141111),
    'foreground-link': Color(0xff6da7ec),
    'foreground-active': Color(0xffe5e5e2),
    'foreground-hover': Color(0xffe5e5e2),
    'layer-canvas': layerCanvas,
    'layer-sidebar': Color(0xff0d0d0b),
    'layer-popover': Color(0xff292927),
    'layer-backdrop': Color.fromRGBO(0, 0, 0, 0.6),
    'layer-backdrop-nested': Color.fromRGBO(0, 0, 0, 0.4),
    'layer-veil': Color.fromRGBO(27, 27, 25, 0.8),
    'layer-card': layerCard,
    'layer-hud': Color(0xff292927),
    'layer-frame': Color(0xff0d0d0b),
    'layer-frame-active': Color(0xffffd440),
    'layer-code': Color(0xff0a0c10),
    'fill-muted': Color(0xff32322f),
    'fill-strong': Color(0xff3a3a37),
    'fill-subtle': Color.fromRGBO(250, 250, 247, 0.03),
    'fill-medium': Color.fromRGBO(250, 250, 247, 0.065),
    'fill-frame-medium': Color.fromRGBO(250, 250, 247, 0.06),
    'fill-cell-hover': fillCellHover,
    'fill-cell-press': Color.fromRGBO(250, 250, 247, 0.12),
    'fill-cell-selected': fillCellSelected,
    'line-strong': Color(0xffe5e5e2),
    'line-seam': Color.fromRGBO(250, 250, 247, 0.259),
    'line-hairline': lineHairline,
    'line-frame-active': Color(0xff141111),
    'line-field': Color(0xffe5e5e2),
    'line-field-hover': Color(0xffe5e5e2),
    'ink': Color(0xfffafaf7),
    'ink-2': Color.fromRGBO(250, 250, 247, 0.02),
    'ink-4': Color.fromRGBO(250, 250, 247, 0.04),
    'ink-6': Color.fromRGBO(250, 250, 247, 0.06),
    'ink-8': Color.fromRGBO(250, 250, 247, 0.08),
    'ink-10': Color.fromRGBO(250, 250, 247, 0.1),
    'ink-16': Color.fromRGBO(250, 250, 247, 0.16),
    'ink-20': Color.fromRGBO(250, 250, 247, 0.2),
    'ink-30': Color.fromRGBO(250, 250, 247, 0.3),
    'ink-40': Color.fromRGBO(250, 250, 247, 0.4),
    'brand-50': Color(0xfffff9ed),
    'brand-100': Color(0xfffff6e3),
    'brand-200': Color(0xffffe9b9),
    'brand-300': Color(0xffffdf91),
    'brand-400': Color(0xffffd440),
    'brand-500': Color(0xffd3ad03),
    'brand-600': Color(0xffa78802),
    'brand-700': Color(0xff7a6300),
    'brand-800': Color(0xff534300),
    'brand-900': Color(0xff2d2300),
    'brand-950': Color(0xff1c1500),
    'brand-strong': Color(0xffffd440),
    'brand-soft': Color.fromRGBO(135, 111, 31, 0.2),
    'brand-edge': Color(0xff141111),
    'brand-glow': Color(0xffffd440),
    'brand-hover': Color(0xffe7c13b),
    'brand-active': Color(0xffe7c13b),
    'you': Color(0xffffd440),
    'selected': Color(0xffffd440),
    'attention-50': Color(0xfffff0f4),
    'attention-100': Color(0xffffe1e8),
    'attention-200': Color(0xfffec1d2),
    'attention-300': Color(0xfffea0bc),
    'attention-400': attention400,
    'attention-500': Color(0xfffe7da8),
    'attention-600': Color(0xffd4086f),
    'attention-700': Color(0xff9f0551),
    'attention-800': Color(0xff700238),
    'attention-900': Color(0xff42011e),
    'attention-950': Color(0xff2f0014),
    'attention-strong': Color(0xffffacc7),
    'attention-soft': Color.fromRGBO(208, 69, 124, 0.161),
    'attention-hover': Color(0xffe78bb1),
    'attention-active': Color(0xffe78bb1),
    'info': Color(0xff27ccf3),
    'info-strong': Color(0xff6ccdea),
    'info-muted': Color.fromRGBO(0, 117, 146, 0.28),
    'info-soft': Color.fromRGBO(0, 95, 122, 0.18),
    'info-hover': Color(0xff25b9dc),
    'info-active': Color(0xff25b9dc),
    'success': Color(0xffa9d877),
    'success-foreground': Color(0xff141111),
    'success-strong': Color(0xffb7e18c),
    'success-muted': Color.fromRGBO(12, 125, 67, 0.28),
    'success-soft': Color.fromRGBO(22, 118, 65, 0.18),
    'warning': Color(0xfff8a16f),
    'warning-foreground': Color(0xff141111),
    'warning-strong': Color(0xffffaf76),
    'warning-muted': Color.fromRGBO(172, 87, 29, 0.28),
    'warning-soft': Color.fromRGBO(158, 81, 30, 0.18),
    'warning-graphic': Color(0xfff89961),
    'warning-hover': Color(0xffe19366),
    'warning-active': Color(0xffe19366),
    'danger': danger,
    'danger-foreground': dangerForeground,
    'danger-strong': Color(0xfff8a49d),
    'danger-muted': Color.fromRGBO(211, 60, 48, 0.3),
    'danger-soft': Color.fromRGBO(201, 49, 38, 0.18),
    'danger-hover': Color(0xffe2685c),
    'danger-active': Color(0xffe2685c),
    'inactive': Color(0xffc0b9b1),
    'inactive-foreground': Color(0xff141111),
    'inactive-soft': Color(0xff32322f),
    'task-status-todo': Color(0xffff6900),
    'task-status-todo-soft': Color.fromRGBO(158, 81, 30, 0.18),
    'task-status-todo-strong': Color(0xffffaf76),
    'task-status-in-progress': Color(0xff27ccf3),
    'task-status-in-progress-soft': Color.fromRGBO(0, 95, 122, 0.18),
    'task-status-in-progress-strong': Color(0xff6ccdea),
    'task-status-in-review': Color(0xff9d8ada),
    'task-status-in-review-soft': Color.fromRGBO(104, 83, 160, 0.239),
    'task-status-in-review-strong': Color(0xffccc4ec),
    'task-status-done': Color(0xff20c16b),
    'task-status-done-soft': Color.fromRGBO(22, 118, 65, 0.18),
    'task-status-done-strong': Color(0xff6ed892),
    'task-status-closed': Color(0xff8f8f8d),
    'task-status-closed-soft': Color(0xff32322f),
    'task-status-closed-strong': Color(0xff9e9e9b),
    'selection': Color.fromRGBO(255, 212, 64, 0.22),
    'selection-dark': Color.fromRGBO(255, 212, 64, 0.22),
    'selection-foreground': Color(0xffe5e5e2),
    'selection-brand': Color.fromRGBO(20, 17, 17, 0.1),
    'sticker-ink': Color(0xff141111),
    'sticker-paper': Color(0xffffffff),
    'sticker-edge': Color.fromRGBO(250, 250, 247, 0.349),
    'sticker-medium': Color.fromRGBO(20, 17, 17, 0.1),
    'sticker-ink-medium': Color.fromRGBO(255, 255, 255, 0.06),
    'presence-online': Color(0xffa9d877),
    'presence-busy': Color(0xffffd440),
    'presence-busy-soft': Color.fromRGBO(135, 111, 31, 0.2),
    'presence-error': Color(0xfff8a16f),
    'presence-offline': Color(0xffc0b9b1),
    'presence-external': Color(0xff27ccf3),
    'read-mark': Color(0xffa9d877),
  };

  /// Every shadow (`elevation-*`, `focus-ring`) keyed by CSS name.
  static const Map<String, RaftShadow> shadows = {
    'elevation-float': elevationFloat,
    'elevation-sticker': elevationSticker,
    'focus-ring': focusRing,
  };

  /// Every dimension / font-weight token keyed by CSS name (px or CSS weight).
  static const Map<String, double> metrics = {
    'fade-edge': fadeEdge,
    'fade-content': 48,
    'field-font-size': 16,
    'field-line-height': 24,
    'field-gap': 12,
    'card-title-font-size': 16,
    'card-title-line-height': 24,
    'control-height': controlHeight,
    'control-height-small': controlHeightSmall,
    'control-height-compact': 22,
    'control-radius-compact': 6,
    'control-height-cta': 52,
    'control-icon-size': 22,
    'control-hit-inset': 0,
    'control-embedded-inset': 6,
    'control-embedded-size': 32,
    'control-air': 6,
    'control-radius': controlRadius,
    'header-height': headerHeight,
    'header-air': headerAir,
    'header-height-short': 48,
    'bar-button-size': barButtonSize,
    'bar-button-radius': barButtonRadius,
    'bar-icon-size': 22,
    'row-action-size': 28,
    'frame-item-height': 36,
    'switch-width': 50,
    'switch-height': 30,
    'row-height': 38,
    'option-height': 36,
    'popup-list-min-height': 188,
    'settings-row-inset': 12,
    'list-row-min-height': 56,
    'list-row-inset': 8,
    'list-toolbar-air': 8,
    'list-toolbar-height': 49,
    'avatar-column-size': 35,
    'avatar-column-gap': 12,
    'section-gap': 32,
    'page-top': 16,
    'page-inset': 16,
    'rail-width': 57,
    'rail-item': 40,
    'rail-width-short': 49,
    'rail-item-short': 36,
    'mobile-nav-height': 52,
    'mobile-nav-inset-bottom-min': 8,
    'timeline-gap-message': 16,
    'timeline-gap-section': 24,
    'timeline-row-inset': 4,
    'field-font-weight': 400,
    'card-title-font-weight': 600,
    'opacity-dimmed': 0.6,
  };
}

/// Legacy aliases published in the current source (removed upstream in 0.57).
/// `deprecated`), keyed by CSS name without `--` -> the current name. Resolve through
/// this table; never rename by hand: `layer-panel` is now `layer-canvas`, while the old
/// `layer-canvas` has no successor.
abstract final class RaftDeprecatedTokenNames {
  static const Map<String, String> byCssName = {
  };

  /// Former names that were dropped without a successor (controls cast no shadow).
  static const Set<String> removed = {
  };
}

/// Published desktop dimension overrides: width >= 768px AND pointer: fine.
/// Touch screens retain the base metrics at every width.
abstract final class RaftDesktopMetrics {
  static const double fadeEdge = 24.0;
  static const double fadeContent = 48.0;
  static const double fieldFontSize = 14.0;
  static const double fieldLineHeight = 22.0;
  static const double fieldGap = 12.0;
  static const double cardTitleFontSize = 14.0;
  static const double cardTitleLineHeight = 22.0;
  static const double controlHeight = 34.0;
  static const double controlHeightSmall = 34.0;
  static const double controlHeightCompact = 20.0;
  static const double controlRadiusCompact = 4.0;
  static const double controlHeightCta = 40.0;
  static const double controlIconSize = 18.0;
  static const double controlHitInset = 5.0;
  static const double controlEmbeddedInset = 6.0;
  static const double controlEmbeddedSize = 22.0;
  static const double controlAir = 6.0;
  static const double controlRadius = 8.0;
  static const double headerHeight = 44.0;
  static const double headerAir = 5.0;
  static const double headerHeightShort = 40.0;
  static const double barButtonSize = 28.0;
  static const double barButtonRadius = 6.0;
  static const double barIconSize = 18.0;
  static const double rowActionSize = 28.0;
  static const double frameItemHeight = 34.0;
  static const double switchWidth = 38.0;
  static const double switchHeight = 22.0;
  static const double rowHeight = 34.0;
  static const double optionHeight = 34.0;
  static const double popupListMinHeight = 178.0;
  static const double settingsRowInset = 12.0;
  static const double listRowMinHeight = 56.0;
  static const double listRowInset = 8.0;
  static const double listToolbarAir = 8.0;
  static const double listToolbarHeight = 44.0;
  static const double avatarColumnSize = 35.0;
  static const double avatarColumnGap = 12.0;
  static const double sectionGap = 24.0;
  static const double pageTop = 12.0;
  static const double pageInset = 16.0;
  static const double railWidth = 49.0;
  static const double railItem = 36.0;
  static const double railWidthShort = 49.0;
  static const double railItemShort = 36.0;
  static const double mobileNavHeight = 52.0;
  static const double mobileNavInsetBottomMin = 8.0;
  static const double timelineGapMessage = 16.0;
  static const double timelineGapSection = 24.0;
  static const double timelineRowInset = 4.0;
  static const Map<String, double> byCssName = {
    'fade-edge': fadeEdge,
    'fade-content': fadeContent,
    'field-font-size': fieldFontSize,
    'field-line-height': fieldLineHeight,
    'field-gap': fieldGap,
    'card-title-font-size': cardTitleFontSize,
    'card-title-line-height': cardTitleLineHeight,
    'control-height': controlHeight,
    'control-height-small': controlHeightSmall,
    'control-height-compact': controlHeightCompact,
    'control-radius-compact': controlRadiusCompact,
    'control-height-cta': controlHeightCta,
    'control-icon-size': controlIconSize,
    'control-hit-inset': controlHitInset,
    'control-embedded-inset': controlEmbeddedInset,
    'control-embedded-size': controlEmbeddedSize,
    'control-air': controlAir,
    'control-radius': controlRadius,
    'header-height': headerHeight,
    'header-air': headerAir,
    'header-height-short': headerHeightShort,
    'bar-button-size': barButtonSize,
    'bar-button-radius': barButtonRadius,
    'bar-icon-size': barIconSize,
    'row-action-size': rowActionSize,
    'frame-item-height': frameItemHeight,
    'switch-width': switchWidth,
    'switch-height': switchHeight,
    'row-height': rowHeight,
    'option-height': optionHeight,
    'popup-list-min-height': popupListMinHeight,
    'settings-row-inset': settingsRowInset,
    'list-row-min-height': listRowMinHeight,
    'list-row-inset': listRowInset,
    'list-toolbar-air': listToolbarAir,
    'list-toolbar-height': listToolbarHeight,
    'avatar-column-size': avatarColumnSize,
    'avatar-column-gap': avatarColumnGap,
    'section-gap': sectionGap,
    'page-top': pageTop,
    'page-inset': pageInset,
    'rail-width': railWidth,
    'rail-item': railItem,
    'rail-width-short': railWidthShort,
    'rail-item-short': railItemShort,
    'mobile-nav-height': mobileNavHeight,
    'mobile-nav-inset-bottom-min': mobileNavInsetBottomMin,
    'timeline-gap-message': timelineGapMessage,
    'timeline-gap-section': timelineGapSection,
    'timeline-row-inset': timelineRowInset,
  };
}

/// `--radius-*` of styles.css @theme: pixels are hard, containers are soft.
abstract final class RaftRadius {
  /// `--radius-sticker: 4px`
  static const double sticker = 4.0;
  /// `--radius-chip: 6px`
  static const double chip = 6.0;
  /// `--radius-control: 8px`
  static const double control = 8.0;
  /// `--radius-container: 10px`
  static const double container = 10.0;
  /// `--radius-dialog: 16px`
  static const double dialog = 16.0;
  static const Map<String, double> byName = {
    'sticker': sticker,
    'chip': chip,
    'control': control,
    'container': container,
    'dialog': dialog,
  };
}

/// One `--text-*` style of styles.css @theme. Line height is absolute px; weight and
/// letter spacing (em, multiply by the font size) are null when the style does not set them.
@immutable
class RaftTypeStyle {
  const RaftTypeStyle(this.fontSize, this.lineHeight, {this.fontWeight, this.letterSpacingEm});
  final double fontSize;
  final double lineHeight;
  final int? fontWeight;
  final double? letterSpacingEm;
  /// Flutter `TextStyle.height` factor.
  double get height => lineHeight / fontSize;
}

/// The Raft type scale (`--text-hero` ... `--text-mono-code`).
abstract final class RaftTypeScale {
  /// `--text-hero`
  static const RaftTypeStyle hero = RaftTypeStyle(40.0, 44.0, fontWeight: 700, letterSpacingEm: -0.03);
  /// `--text-display`
  static const RaftTypeStyle display = RaftTypeStyle(34.0, 40.0, fontWeight: 700, letterSpacingEm: -0.02);
  /// `--text-title`
  static const RaftTypeStyle title = RaftTypeStyle(22.0, 28.0, fontWeight: 700, letterSpacingEm: -0.01);
  /// `--text-headline`
  static const RaftTypeStyle headline = RaftTypeStyle(17.0, 22.0, fontWeight: 700);
  /// `--text-body`
  static const RaftTypeStyle body = RaftTypeStyle(16.0, 24.0);
  /// `--text-subhead`
  static const RaftTypeStyle subhead = RaftTypeStyle(15.0, 20.0);
  /// `--text-callout`
  static const RaftTypeStyle callout = RaftTypeStyle(14.0, 20.0);
  /// `--text-footnote`
  static const RaftTypeStyle footnote = RaftTypeStyle(13.0, 18.0);
  /// `--text-caption`
  static const RaftTypeStyle caption = RaftTypeStyle(12.0, 16.0, fontWeight: 500);
  /// `--text-label`
  static const RaftTypeStyle label = RaftTypeStyle(11.0, 13.0, fontWeight: 600);
  /// `--text-mono-meta`
  static const RaftTypeStyle monoMeta = RaftTypeStyle(12.0, 16.0);
  /// `--text-mono-code`
  static const RaftTypeStyle monoCode = RaftTypeStyle(13.0, 20.0);
  /// `--text-control`
  static const RaftTypeStyle control = RaftTypeStyle(13.0, 18.0);
  static const Map<String, RaftTypeStyle> byName = {
    'hero': hero,
    'display': display,
    'title': title,
    'headline': headline,
    'body': body,
    'subhead': subhead,
    'callout': callout,
    'footnote': footnote,
    'caption': caption,
    'label': label,
    'mono-meta': monoMeta,
    'mono-code': monoCode,
    'control': control,
  };
}

/// Desktop type (`@media (width >= 48rem) and (pointer: fine)` of styles.css): size and line height
/// of the slots that change; weight and tracking stay those of [RaftTypeScale]. A phone and a touch
/// screen at any width keep the base scale.
abstract final class RaftDesktopTypeScale {
  /// `--text-headline` on desktop
  static const RaftTypeStyle headline = RaftTypeStyle(16.0, 24.0, fontWeight: 700);
  /// `--text-body` on desktop
  static const RaftTypeStyle body = RaftTypeStyle(14.0, 22.0);
  /// `--text-subhead` on desktop
  static const RaftTypeStyle subhead = RaftTypeStyle(14.0, 22.0);
  /// `--text-callout` on desktop
  static const RaftTypeStyle callout = RaftTypeStyle(14.0, 22.0);
  /// `--text-footnote` on desktop
  static const RaftTypeStyle footnote = RaftTypeStyle(12.0, 18.0);
  /// `--text-caption` on desktop
  static const RaftTypeStyle caption = RaftTypeStyle(12.0, 18.0, fontWeight: 500);
  /// `--text-mono-meta` on desktop
  static const RaftTypeStyle monoMeta = RaftTypeStyle(12.0, 18.0);
  /// `--text-mono-code` on desktop
  static const RaftTypeStyle monoCode = RaftTypeStyle(13.0, 20.0);
  /// `--text-control` on desktop
  static const RaftTypeStyle control = RaftTypeStyle(14.0, 22.0);
  static const Map<String, RaftTypeStyle> byName = {
    'headline': headline,
    'body': body,
    'subhead': subhead,
    'callout': callout,
    'footnote': footnote,
    'caption': caption,
    'mono-meta': monoMeta,
    'mono-code': monoCode,
    'control': control,
  };
}

/// `--ease-*` of styles.css @theme.
abstract final class RaftEase {
  /// `--ease-slide: cubic-bezier(0.32, 0.72, 0, 1)`
  static const Cubic slide = Cubic(0.32, 0.72, 0.0, 1.0);
}
