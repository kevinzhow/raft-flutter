// Runtime for generated raft-ui component recipes (`*.g.dart` in this folder).
//
// The generator (tool/recipes/gen_dart.mjs) emits, per tailwind-variants
// recipe, the exact class lists produced by tailwind-variants + raft-ui `cn`
// for every variant combination, and one global table of Tailwind utilities
// compiled to CSS declarations. This file applies the CSS cascade for a set of
// interaction states, resolves `var()` / `calc()`, and projects the result onto
// Flutter types. Colours and shadows that come from foundation tokens stay
// symbolic ([TokenRef]) until resolved with a [RaftTokenResolver].
//
// The algorithms mirror tool/recipes/lib/{css-value,cascade}.mjs; parity is
// checked by test/recipes/recipe_parity_test.dart.
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../src/css_recipe_decoration.dart';
import '../src/lru_cache.dart';
export '../src/css_recipe_decoration.dart';

// ---------------------------------------------------------------- CSS values

/// Parsed CSS value (see tool/recipes/lib/css-value.mjs for the grammar).
sealed class CssValue {
  const CssValue();

  /// JSON form identical to the generator's AST (used by parity tests).
  Object? toJson();
}

final class CssNum extends CssValue {
  const CssNum(this.value, [this.unit = '']);
  final double value;

  /// '' (unitless), 'px', 'em', '%', 'ms', 'deg', 'vh', ...
  final String unit;
  @override
  Object? toJson() => {'t': 'num', 'v': value, 'u': unit};
  @override
  String toString() => '${_fmt(value)}$unit';
}

final class CssKeyword extends CssValue {
  const CssKeyword(this.value);
  final String value;
  @override
  Object? toJson() => {'t': 'kw', 'v': value};
  @override
  String toString() => value;
}

final class CssString extends CssValue {
  const CssString(this.value);
  final String value;
  @override
  Object? toJson() => {'t': 'str', 'v': value};
  @override
  String toString() => '"$value"';
}

final class CssColor extends CssValue {
  const CssColor(this.argb, [this.source, this.paint]);
  final int argb;
  final String? source;

  /// Chrome-composite fit for translucent literals (tool/gen-tokens,
  /// tool/recipes/chrome-literal-fits.json): the Flutter colour whose
  /// source-over reproduces Chromium's bytes. Null for opaque literals, whose
  /// [argb] already equals what Chromium paints.
  final Color? paint;
  Color get color => paint ?? Color(argb);
  @override
  Object? toJson() => {'t': 'color', 'argb': argb};
  @override
  String toString() => source ?? '#${argb.toRadixString(16).padLeft(8, '0')}';
}

/// `var(--name, fallback)`. [token] is set when `--name` is a raft-ui
/// foundation token (lowerCamelCase name, e.g. `primary400`).
final class CssVar extends CssValue {
  const CssVar(this.name, [this.fallback, this.token]);
  final String name;
  final CssValue? fallback;
  final String? token;
  @override
  Object? toJson() => {
    't': 'var',
    'name': name,
    'fb': fallback?.toJson(),
    if (token != null) 'token': token,
  };
  @override
  String toString() => token != null
      ? 'token($token${fallback != null ? ', $fallback' : ''})'
      : 'var($name${fallback != null ? ', $fallback' : ''})';
}

final class CssFunction extends CssValue {
  const CssFunction(this.name, this.args);
  final String name;
  final List<CssValue> args;
  @override
  Object? toJson() => {
    't': 'fn',
    'name': name,
    'args': [for (final a in args) a.toJson()],
  };
  @override
  String toString() => '$name(${args.join(', ')})';
}

final class CssCalc extends CssValue {
  const CssCalc(this.expr);
  final CssValue expr;
  @override
  Object? toJson() => {'t': 'calc', 'e': expr.toJson()};
  @override
  String toString() => 'calc($expr)';
}

final class CssOp extends CssValue {
  const CssOp(this.op, this.a, this.b);
  final String op;
  final CssValue a;
  final CssValue b;
  @override
  Object? toJson() => {'t': 'op', 'op': op, 'a': a.toJson(), 'b': b.toJson()};
  @override
  String toString() => '($a $op $b)';
}

final class CssSeq extends CssValue {
  const CssSeq(this.items);
  final List<CssValue> items;
  @override
  Object? toJson() => {
    't': 'seq',
    'items': [for (final a in items) a.toJson()],
  };
  @override
  String toString() => items.join(' ');
}

final class CssList extends CssValue {
  const CssList(this.items);
  final List<CssValue> items;
  @override
  Object? toJson() => {
    't': 'list',
    'items': [for (final a in items) a.toJson()],
  };
  @override
  String toString() => items.join(', ');
}

final class CssSlash extends CssValue {
  const CssSlash();
  @override
  Object? toJson() => {'t': 'slash'};
  @override
  String toString() => '/';
}

/// Guaranteed-invalid value (unresolvable `var()` without fallback).
final class CssUnset extends CssValue {
  const CssUnset();
  @override
  Object? toJson() => {'t': 'unset'};
  @override
  String toString() => 'unset';
}

/// Canonical text form of a value (mirrors `canon()` in tool/recipes/gen_dart.mjs;
/// used by the JS/Dart parity test).
String raftCssCanonical(CssValue v) => switch (v) {
  CssNum(:final value, :final unit) => '${_canonNum(value)}$unit',
  CssKeyword(:final value) => value,
  CssString(:final value) => '"$value"',
  CssColor(:final argb) => '#${argb.toRadixString(16).padLeft(8, '0')}',
  CssVar(:final name, :final fallback, :final token) =>
    '${token != null ? 'token' : 'var'}(${token ?? name}${fallback != null ? '|${raftCssCanonical(fallback)}' : ''})',
  CssFunction(:final name, :final args) =>
    '$name(${args.map(raftCssCanonical).join(', ')})',
  CssCalc(:final expr) => 'calc(${raftCssCanonical(expr)})',
  CssOp(:final op, :final a, :final b) =>
    '(${raftCssCanonical(a)} $op ${raftCssCanonical(b)})',
  CssSeq(:final items) => items.map(raftCssCanonical).join(' '),
  CssList(:final items) => items.map(raftCssCanonical).join(', '),
  CssSlash() => '/',
  CssUnset() => 'unset',
};

String _canonNum(double v) {
  final x = double.parse(v.toStringAsFixed(6));
  if (x == x.roundToDouble() && x.abs() < 1e15) return x.toInt().toString();
  return x.toString();
}

String _fmt(double v) {
  if (v == v.roundToDouble() && v.abs() < 1e15) return v.toInt().toString();
  return double.parse(v.toStringAsFixed(6)).toString();
}

// ------------------------------------------------------------ table records

/// One CSS declaration of a utility (longhand, physical LTR sides).
final class RaftDecl {
  const RaftDecl(this.property, this.value, [this.important = false]);
  final String property;
  final CssValue value;
  final bool important;
}

/// Declarations of a utility that apply under [atoms] to [target]
/// ('self', '::before', '::after', '::placeholder', or a descendant selector
/// where `&` stands for the element).
final class RaftLayer {
  const RaftLayer(this.target, this.atoms, this.specificity, this.decls);
  final String target;
  final List<String> atoms;

  /// a * 1e6 + b * 1e3 + c.
  final int specificity;
  final List<RaftDecl> decls;
}

enum RaftUtilityStatus { resolved, descendant, marker, noCss }

/// A Tailwind class compiled by Tailwind v4 (`order` = position in the
/// compiled stylesheet, i.e. the cascade order among equal specificity).
final class RaftUtility {
  const RaftUtility(this.name, this.order, this.status, this.layers);
  final String name;
  final int order;
  final RaftUtilityStatus status;
  final List<RaftLayer> layers;
}

// -------------------------------------------------------------------- states

/// Interaction / environment state for recipe resolution.
///
/// [flags] are condition atoms; the common ones are constants on this class.
/// Attribute atoms follow `name=value` (`data-loading=true`) or `name`
/// (`data-open`); group/peer atoms are `group/<name>:<atom>`; `:has()` atoms
/// are `has:<relative selector>`. Media queries match against
/// [viewportWidth] / [viewportHeight] / [containerWidth] (logical px); when
/// those are null, width/height-conditioned rules do not apply.
class RaftRecipeStates {
  const RaftRecipeStates([
    this.flags = const <String>{},
    this.viewportWidth,
    this.viewportHeight,
    this.containerWidth,
  ]);

  static const RaftRecipeStates none = RaftRecipeStates();

  static const String hover = 'hover';
  static const String active = 'active';
  static const String focus = 'focus';
  static const String focusVisible = 'focus-visible';
  static const String focusWithin = 'focus-within';
  static const String disabled = 'disabled';
  static const String ariaDisabled = 'aria-disabled=true';
  static const String loading = 'data-loading=true';
  static const String checked = 'data-checked';
  static const String dark = 'dark';
  static const String motionReduce = 'motion-reduce';

  /// Touch-only device (`@media (hover: none)`); hover rules assume a hover
  /// capable pointer, so simply never pass [hover] on touch.
  static const String hoverNone = 'hover-none';

  /// Button-style `has-data-[icon=inline-start|end]:` padding adjustments.
  static const String iconInlineStart = 'has:data-icon=inline-start';
  static const String iconInlineEnd = 'has:data-icon=inline-end';

  final Set<String> flags;
  final double? viewportWidth;
  final double? viewportHeight;
  final double? containerWidth;

  RaftRecipeStates copyWith({
    Set<String>? flags,
    double? viewportWidth,
    double? viewportHeight,
    double? containerWidth,
  }) => RaftRecipeStates(
    flags ?? this.flags,
    viewportWidth ?? this.viewportWidth,
    viewportHeight ?? this.viewportHeight,
    containerWidth ?? this.containerWidth,
  );

  static final RegExp _media = RegExp(
    r'^(width|height|container-width)(>=|<=|<|>)([\d.]+)$',
  );

  bool matches(String atom) {
    if (atom.startsWith('not:')) return !matches(atom.substring(4));
    final m = _media.firstMatch(atom);
    if (m != null) {
      final v = switch (m.group(1)) {
        'width' => viewportWidth,
        'height' => viewportHeight,
        _ => containerWidth,
      };
      if (v == null) return false;
      final n = double.parse(m.group(3)!);
      return switch (m.group(2)) {
        '>=' => v >= n,
        '<=' => v <= n,
        '<' => v < n,
        _ => v > n,
      };
    }
    return flags.contains(atom);
  }
}

// --------------------------------------------------------------- token refs

/// Reference to a raft-ui foundation token by its lowerCamelCase name
/// (`--primary-400` -> `primary400`, `--theme-shadow-sm` -> `themeShadowSm`).
@immutable
final class TokenRef {
  const TokenRef(this.name);
  final String name;

  /// CSS custom property name.
  String get cssName =>
      '--${name.replaceAllMapped(RegExp(r'([A-Z]|(?<=[a-z])[0-9]+)'), (m) => '-${m[0]!.toLowerCase()}')}';
  @override
  bool operator ==(Object other) => other is TokenRef && other.name == name;
  @override
  int get hashCode => name.hashCode;
  @override
  String toString() => 'TokenRef($name)';
}

/// Resolves foundation tokens for the active theme (Raft light / dark). Bind this to the generated token ThemeExtension.
abstract class RaftTokenResolver {
  const RaftTokenResolver();

  Color color(String name);

  /// Shadow token (e.g. `themeShadowSm`) in Flutter paint order.
  List<BoxShadow> shadow(String name);

  /// Numeric token in logical px for lengths, raw for unitless values
  /// (e.g. `fieldFontSize`, `fieldFontWeight`). Null when unknown.
  double? number(String name) => null;

  /// Font family token (e.g. `headingFont`): the primary family name.
  String? fontFamily(String name) => null;

  /// Regional glyph locale, independent of translated UI copy.
  Locale? get textLocale => null;

  /// A component value from a theme pack. Null keeps the source declaration.
  /// Foundation-only resolvers and offline CSS parity therefore stay exact.
  CssValue? recipeValue(RaftRecipeTokenKind kind, String name) => null;
}

enum RaftRecipeTokenKind { number, color, shadow }

/// One measured property binding, scoped to a recipe slot and CSS target.
/// Conditions are explicit axes and selector atoms, never inferred from a
/// numeric value shared by unrelated utilities.
class RaftRecipePackBinding {
  const RaftRecipePackBinding(
    this.slot,
    this.property,
    this.kind,
    this.token, {
    this.target = 'self',
    this.unit = 'px',
    this.props = const {},
    this.when = const [],
    this.unless = const [],
  });

  final String slot, property, token, target, unit;
  final RaftRecipeTokenKind kind;
  final Map<String, String> props;
  final List<String> when, unless;

  bool matches(RaftRecipeContext context) =>
      slot == context.slot &&
      props.entries.every((e) => context.props[e.key] == e.value) &&
      when.every(context.states.matches) &&
      !unless.any(context.states.matches);
}

/// Retained at the resolution boundary for source and visual diagnostics.
class RaftRecipeContext {
  const RaftRecipeContext(this.recipe, this.slot, this.props, this.states);
  final String recipe, slot;
  final Map<String, String?> props;
  final RaftRecipeStates states;
}

/// A colour that may depend on foundation tokens.
sealed class RaftColorRef {
  const RaftColorRef();

  /// Name of the token when this is a plain token reference.
  String? get tokenName => null;

  Color resolve(RaftTokenResolver tokens, {Color? currentColor});

  static RaftColorRef? fromCss(CssValue? v) {
    switch (v) {
      case CssColor(:final color):
        return RaftLiteralColor(color);
      case CssVar(:final token?, :final fallback):
        return RaftTokenColor(TokenRef(token), fromCss(fallback));
      case CssKeyword(value: 'currentcolor'):
        return const RaftCurrentColor();
      case CssFunction(name: 'color-mix', :final args) when args.length == 3:
        final space = args[0] is CssSeq
            ? (args[0] as CssSeq).items.elementAtOrNull(1)
            : null;
        final a = _mixPart(args[1]);
        final b = _mixPart(args[2]);
        if (space is! CssKeyword || a == null || b == null) return null;
        return RaftMixedColor(space.value, a.$1, a.$2, b.$1, b.$2);
      default:
        return null;
    }
  }

  static (RaftColorRef, double?)? _mixPart(CssValue v) {
    final items = v is CssSeq ? v.items : [v];
    CssValue? color;
    double? pct;
    for (final x in items) {
      if (x is CssNum && x.unit == '%') {
        pct = x.value / 100;
      } else {
        color ??= x;
      }
    }
    final ref = fromCss(color);
    return ref == null ? null : (ref, pct);
  }
}

final class RaftLiteralColor extends RaftColorRef {
  const RaftLiteralColor(this.value);
  final Color value;
  @override
  Color resolve(RaftTokenResolver tokens, {Color? currentColor}) => value;
  @override
  bool operator ==(Object other) =>
      other is RaftLiteralColor && other.value == value;
  @override
  int get hashCode => value.hashCode;
  @override
  String toString() =>
      'RaftLiteralColor(0x${value.toARGB32().toRadixString(16)})';
}

final class RaftTokenColor extends RaftColorRef {
  const RaftTokenColor(this.token, [this.fallback]);
  final TokenRef token;
  final RaftColorRef? fallback;
  @override
  String? get tokenName => token.name;
  @override
  Color resolve(RaftTokenResolver tokens, {Color? currentColor}) =>
      tokens.color(token.name);
  @override
  bool operator ==(Object other) =>
      other is RaftTokenColor && other.token == token;
  @override
  int get hashCode => token.hashCode;
  @override
  String toString() => 'RaftTokenColor(${token.name})';
}

final class RaftCurrentColor extends RaftColorRef {
  const RaftCurrentColor();
  @override
  Color resolve(RaftTokenResolver tokens, {Color? currentColor}) =>
      currentColor ?? const Color(0xFF000000);
}

/// CSS `color-mix(in <space>, a pa, b pb)` (oklab / oklch).
final class RaftMixedColor extends RaftColorRef {
  const RaftMixedColor(this.space, this.a, this.pa, this.b, this.pb);
  final String space;
  final RaftColorRef a;
  final double? pa;
  final RaftColorRef b;
  final double? pb;
  @override
  Color resolve(RaftTokenResolver tokens, {Color? currentColor}) {
    final x = a.resolve(tokens, currentColor: currentColor).toARGB32();
    final y = b.resolve(tokens, currentColor: currentColor).toARGB32();
    return Color(raftMixColors(space, x, pa, y, pb) ?? x);
  }

  @override
  String toString() => 'RaftMixedColor($space, $a ${pa ?? ''}, $b ${pb ?? ''})';
}

/// One `box-shadow` layer.
sealed class RaftShadowLayer {
  const RaftShadowLayer();
}

/// A shadow token (`--theme-shadow-sm`), resolved by [RaftTokenResolver.shadow].
final class RaftTokenShadow extends RaftShadowLayer {
  const RaftTokenShadow(this.token);
  final TokenRef token;
  @override
  bool operator ==(Object other) =>
      other is RaftTokenShadow && other.token == token;
  @override
  int get hashCode => token.hashCode;
  @override
  String toString() => 'RaftTokenShadow(${token.name})';
}

final class RaftLiteralShadow extends RaftShadowLayer {
  const RaftLiteralShadow({
    required this.offset,
    required this.blur,
    required this.spread,
    required this.color,
    this.inset = false,
  });
  final bool inset;
  final Offset offset;
  final double blur;
  final double spread;
  final RaftColorRef color;
  @override
  String toString() =>
      'RaftLiteralShadow(${inset ? 'inset ' : ''}$offset blur $blur spread $spread $color)';
}

extension RaftShadowLayers on List<RaftShadowLayer> {
  /// Outer shadows as Flutter [BoxShadow]s in Flutter paint order (CSS lists
  /// the top-most shadow first; Flutter paints the first entry first).
  /// Inset layers are skipped — see [insetLayers].
  List<BoxShadow> toBoxShadows(
    RaftTokenResolver tokens, {
    Color? currentColor,
  }) {
    final out = <BoxShadow>[];
    for (final layer in reversed) {
      switch (layer) {
        case RaftTokenShadow(:final token):
          out.addAll(tokens.shadow(token.name));
        case RaftLiteralShadow(inset: false):
          out.add(
            BoxShadow(
              color: layer.color.resolve(tokens, currentColor: currentColor),
              offset: layer.offset,
              blurRadius: layer.blur,
              spreadRadius: layer.spread,
            ),
          );
        case RaftLiteralShadow():
          break;
      }
    }
    return out;
  }

  List<RaftLiteralShadow> get insetLayers => [
    for (final l in this)
      if (l is RaftLiteralShadow && l.inset) l,
  ];
}

// ------------------------------------------------------------ recipe tables

/// A tailwind-variants variant axis. Combination tables are laid out in
/// mixed radix over the axes (first axis most significant); an axis that
/// [allowsUnset] reserves option 0 for "prop omitted".
final class RaftRecipeAxis {
  const RaftRecipeAxis(
    this.name,
    this.values,
    this.defaultValue,
    this.allowsUnset,
  );
  final String name;
  final List<String> values;
  final String? defaultValue;
  final bool allowsUnset;

  int optionIndex(String? value) {
    final v = value ?? (allowsUnset ? null : defaultValue);
    if (v == null) {
      if (allowsUnset) return 0;
      throw ArgumentError('Recipe axis "$name" requires a value');
    }
    final i = values.indexOf(v);
    if (i < 0) {
      throw ArgumentError.value(value, name, 'expected one of $values');
    }
    return allowsUnset ? i + 1 : i;
  }

  int get optionCount => values.length + (allowsUnset ? 1 : 0);
}

final _generatedSlotTemplates =
    Expando<RaftLruCache<_SlotTemplateKey, RaftSlotStyle>>(
      'generated recipe slots',
    );

class _SlotTemplateKey {
  _SlotTemplateKey(List<int> classes, RaftRecipeStates states)
    : classes = List.of(classes),
      flags = states.flags.toList()..sort(),
      width = states.viewportWidth,
      height = states.viewportHeight,
      containerWidth = states.containerWidth;
  final List<int> classes;
  final List<String> flags;
  final double? width, height, containerWidth;

  @override
  bool operator ==(Object other) =>
      other is _SlotTemplateKey &&
      width == other.width &&
      height == other.height &&
      containerWidth == other.containerWidth &&
      listEquals(classes, other.classes) &&
      listEquals(flags, other.flags);
  @override
  int get hashCode => Object.hash(
    Object.hashAll(classes),
    Object.hashAll(flags),
    width,
    height,
    containerWidth,
  );
}

// Returned styles retain their existing mutable collection API. No caller can
// mutate another caller's cached template, including nested CSS value lists.
CssValue _copySlotValue(CssValue value) => switch (value) {
  CssFunction(:final name, :final args) => CssFunction(name, [
    for (final v in args) _copySlotValue(v),
  ]),
  CssSeq(:final items) => CssSeq([for (final v in items) _copySlotValue(v)]),
  CssList(:final items) => CssList([for (final v in items) _copySlotValue(v)]),
  CssCalc(:final expr) => CssCalc(_copySlotValue(expr)),
  CssOp(:final op, :final a, :final b) => CssOp(
    op,
    _copySlotValue(a),
    _copySlotValue(b),
  ),
  CssVar(:final name, :final fallback, :final token) => CssVar(
    name,
    fallback == null ? null : _copySlotValue(fallback),
    token,
  ),
  _ => value,
};

RaftSlotStyle _bindSlotTemplate(
  RaftSlotStyle template,
  RaftTokenResolver? tokens,
) => RaftSlotStyle(
  {for (final e in template.properties.entries) e.key: _copySlotValue(e.value)},
  {
    for (final e in template.targets.entries)
      e.key: {for (final p in e.value.entries) p.key: _copySlotValue(p.value)},
  },
  List.of(template.classes),
  tokens,
);

/// Resolves every slot of an immutable generated recipe for one combination.
///
/// Cascaded templates are bounded and shared; the current [tokens] are bound
/// separately on every call. Use [RaftRecipeEngine.resolveSlot] directly for
/// rule tables that change at runtime.
List<RaftSlotStyle> raftResolveRecipe(
  RaftRecipeEngine engine,
  List<RaftRecipeAxis> axes,
  List<List<int>> lists,
  List<List<int>> combos,
  List<String?> values,
  RaftRecipeStates states,
  RaftTokenResolver? tokens, {
  String? recipeName,
  List<String> slotNames = const [],
  List<RaftRecipePackBinding> bindings = const [],
}) {
  var index = 0;
  for (var k = 0; k < axes.length; k++) {
    index = index * axes[k].optionCount + axes[k].optionIndex(values[k]);
  }
  final cache = _generatedSlotTemplates[engine] ??=
      RaftLruCache<_SlotTemplateKey, RaftSlotStyle>(512);
  final props = Map<String, String?>.unmodifiable({
    for (var i = 0; i < axes.length; i++)
      axes[i].name:
          values[i] ?? (axes[i].allowsUnset ? null : axes[i].defaultValue),
  });
  final contextStates = RaftRecipeStates(
    Set.unmodifiable(states.flags),
    states.viewportWidth,
    states.viewportHeight,
    states.containerWidth,
  );
  return [
    for (var i = 0; i < combos[index].length; i++)
      _bindRecipePack(
        _bindSlotTemplate(
          cache.putIfAbsent(
            _SlotTemplateKey(lists[combos[index][i]], states),
            () => engine.resolveSlot(lists[combos[index][i]], states),
          ),
          tokens,
        ),
        recipeName == null
            ? null
            : RaftRecipeContext(recipeName, slotNames[i], props, contextStates),
        bindings,
      ),
  ];
}

RaftSlotStyle _bindRecipePack(
  RaftSlotStyle style,
  RaftRecipeContext? context,
  List<RaftRecipePackBinding> bindings,
) {
  if (context == null) return style;
  // The cascade cache contains source data only. Mutate this caller's copy so
  // a user pack, state or slot can never contaminate another resolved style.
  for (final binding in bindings) {
    if (!binding.matches(context)) continue;
    final value = style.tokens?.recipeValue(binding.kind, binding.token);
    if (value == null) continue;
    final target = binding.target == 'self'
        ? style.properties
        : style.targets.putIfAbsent(binding.target, () => {});
    target[binding.property] = value is CssNum
        ? CssNum(value.value, binding.unit)
        : value;
  }
  return RaftSlotStyle.contextual(
    style.properties,
    style.targets,
    style.classes,
    style.tokens,
    context: context,
  );
}

// -------------------------------------------------------------------- engine

class _Entry {
  _Entry(this.specificity, this.order, this.layerIndex, this.layer);
  final int specificity;
  final int order;
  final int layerIndex;
  final RaftLayer layer;
}

/// Cascade + value resolution over the generated utility table.
final class RaftRecipeEngine {
  const RaftRecipeEngine(this.utilities, this.registered);
  final List<RaftUtility> utilities;

  /// `@property` registered (non-inheriting) custom properties and their
  /// initial values (null when the registration has no initial value).
  final Map<String, CssValue?> registered;

  /// Entries retained by [raftResolveRecipe], capped at 512 per engine.
  @visibleForTesting
  int get debugTemplateCacheSize => _generatedSlotTemplates[this]?.length ?? 0;

  RaftSlotStyle resolveSlot(
    List<int> classIndices,
    RaftRecipeStates states, [
    RaftTokenResolver? tokens,
  ]) {
    final byTarget = <String, List<_Entry>>{};
    for (final ci in classIndices) {
      final u = utilities[ci];
      for (var li = 0; li < u.layers.length; li++) {
        final layer = u.layers[li];
        if (!layer.atoms.every(states.matches)) continue;
        (byTarget[layer.target] ??= []).add(
          _Entry(layer.specificity, u.order, li, layer),
        );
      }
    }
    final declared = <String, Map<String, CssValue>>{};
    for (final MapEntry(key: target, value: entries) in byTarget.entries) {
      entries.sort((a, b) {
        final s = a.specificity.compareTo(b.specificity);
        if (s != 0) return s;
        final o = a.order.compareTo(b.order);
        return o != 0 ? o : a.layerIndex.compareTo(b.layerIndex);
      });
      final props = <String, CssValue>{};
      for (final important in const [false, true]) {
        for (final e in entries) {
          for (final d in e.layer.decls) {
            if (d.important == important) props[d.property] = d.value;
          }
        }
      }
      declared[target] = props;
    }
    final self = declared.putIfAbsent('self', () => {});
    final evaluated = <String, Map<String, CssValue>>{};
    for (final MapEntry(key: target, value: props) in declared.entries) {
      CssValue? lookup(String name) {
        final own = props[name];
        if (own != null) return own;
        if (target != 'self' && !registered.containsKey(name)) {
          return self[name];
        }
        return null;
      }

      final ctx = _EvalContext(lookup, registered);
      evaluated[target] = {
        for (final e in props.entries) e.key: ctx.evaluate(e.value, 0),
      };
    }
    final classes = [for (final ci in classIndices) utilities[ci].name];
    return RaftSlotStyle(
      evaluated['self']!,
      {
        for (final e in evaluated.entries)
          if (e.key != 'self') e.key: e.value,
      },
      classes,
      tokens,
    );
  }
}

class _EvalContext {
  _EvalContext(this.lookup, this.registered);
  final CssValue? Function(String name) lookup;
  final Map<String, CssValue?> registered;

  CssValue evaluate(CssValue node, int depth) {
    if (depth > 64) return const CssUnset();
    switch (node) {
      case CssVar():
        return _evalVar(node, depth);
      case CssCalc(:final expr):
        final e = _evalMath(expr, depth);
        return e is CssNum ? e : CssCalc(e);
      case CssFunction(:final name, args: final rawArgs):
        final args = [for (final a in rawArgs) evaluate(a, depth + 1)];
        if (args.any((a) => a is CssUnset)) return const CssUnset();
        if (name == 'min' || name == 'max' || name == 'clamp') {
          if (args.every(
            (a) => a is CssNum && a.unit == (args[0] as CssNum).unit,
          )) {
            final vs = [for (final a in args) (a as CssNum).value];
            final unit = (args[0] as CssNum).unit;
            final v = name == 'min'
                ? vs.reduce(math.min)
                : name == 'max'
                ? vs.reduce(math.max)
                : math.min(math.max(vs[0], vs[1]), vs[2]);
            return CssNum(v, unit);
          }
        }
        if (name == 'color-mix') {
          return _evalColorMix(args) ?? CssFunction(name, args);
        }
        return CssFunction(name, args);
      case CssSeq(:final items):
        final evaluated = [for (final x in items) evaluate(x, depth + 1)];
        if (evaluated.any((a) => a is CssUnset)) return const CssUnset();
        final flat = [
          for (final x in evaluated) ...(x is CssSeq ? x.items : [x]),
        ];
        if (flat.length == 1) return flat.single;
        if (flat.any((x) => x is CssList)) return _resplit(flat);
        return CssSeq(flat);
      case CssList(:final items):
        final evaluated = [for (final x in items) evaluate(x, depth + 1)];
        if (evaluated.any((a) => a is CssUnset)) return const CssUnset();
        return CssList([
          for (final x in evaluated) ...(x is CssList ? x.items : [x]),
        ]);
      default:
        return node;
    }
  }

  CssValue _resplit(List<CssValue> items) {
    final out = <List<CssValue>>[[]];
    for (final x in items) {
      if (x is CssList) {
        for (var i = 0; i < x.items.length; i++) {
          if (i > 0) out.add([]);
          final y = x.items[i];
          out.last.addAll(y is CssSeq ? y.items : [y]);
        }
      } else {
        out.last.add(x);
      }
    }
    return CssList([for (final s in out) s.length == 1 ? s.single : CssSeq(s)]);
  }

  CssValue _evalVar(CssVar node, int depth) {
    final set = lookup(node.name);
    if (set != null) return evaluate(set, depth + 1);
    final fb = node.fallback == null
        ? null
        : evaluate(node.fallback!, depth + 1);
    if (node.token != null) return CssVar(node.name, fb, node.token);
    if (registered.containsKey(node.name)) {
      final init = registered[node.name];
      if (init != null) return evaluate(init, depth + 1);
    }
    return fb ?? const CssUnset();
  }

  CssValue _evalMath(CssValue e, int depth) {
    if (e is CssOp) {
      final a = _evalMath(e.a, depth + 1);
      final b = _evalMath(e.b, depth + 1);
      return _arith(e.op, a, b) ?? CssOp(e.op, a, b);
    }
    if (e is CssCalc) return _evalMath(e.expr, depth + 1);
    if (e is CssKeyword && e.value == 'infinity') {
      return const CssNum(3.4028234663852886e38);
    }
    final v = evaluate(e, depth + 1);
    if (v is CssCalc) return v.expr;
    if (v is CssSeq && v.items.isEmpty) return const CssNum(0);
    return v;
  }

  static CssValue? _arith(String op, CssValue a, CssValue b) {
    if (a is! CssNum || b is! CssNum) return null;
    switch (op) {
      case '+':
      case '-':
        var unit = a.unit;
        if (a.unit != b.unit) {
          if (a.value == 0 && a.unit != '%') {
            unit = b.unit;
          } else if (b.value == 0 && b.unit != '%') {
            unit = a.unit;
          } else {
            return null;
          }
        }
        return CssNum(op == '+' ? a.value + b.value : a.value - b.value, unit);
      case '*':
        if (a.unit.isNotEmpty && b.unit.isNotEmpty) return null;
        return CssNum(a.value * b.value, a.unit.isNotEmpty ? a.unit : b.unit);
      case '/':
        if (b.unit.isNotEmpty && a.unit != b.unit) return null;
        if (b.value == 0) return null;
        return CssNum(a.value / b.value, b.unit.isNotEmpty ? '' : a.unit);
    }
    return null;
  }

  static CssValue? _evalColorMix(List<CssValue> args) {
    if (args.length != 3) return null;
    final spaceSeq = args[0] is CssSeq ? (args[0] as CssSeq).items : [args[0]];
    final space = spaceSeq.length > 1 && spaceSeq[1] is CssKeyword
        ? (spaceSeq[1] as CssKeyword).value
        : null;
    (CssValue?, double?) part(CssValue n) {
      final items = n is CssSeq ? n.items : [n];
      final color = items.where((x) => x is! CssNum).firstOrNull;
      final pct = items
          .whereType<CssNum>()
          .where((x) => x.unit == '%')
          .firstOrNull;
      return (color, pct == null ? null : pct.value / 100);
    }

    final (ca, pa) = part(args[1]);
    final (cb, pb) = part(args[2]);
    if (ca is! CssColor || cb is! CssColor) return null;
    if (space != 'oklab' && space != 'oklch') return null;
    final argb = raftMixColors(space!, ca.argb, pa, cb.argb, pb);
    return argb == null ? null : CssColor(argb);
  }
}

// --------------------------------------------------------------- colour math

double _srgbToLinear(double c) =>
    c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
double _cbrt(double x) =>
    x < 0 ? -math.pow(-x, 1 / 3).toDouble() : math.pow(x, 1 / 3).toDouble();

// OKLab -> sRGB on Chromium 147's path, bit-exact with tool/gen-tokens and
// tool/recipes (docs/design-tokens.md): OKLab -> LMS -> XYZ-D65 -> Bradford ->
// XYZ-D50 -> inverse skcms sRGB gamut, float32 throughout.
final Float32List _f32 = Float32List(1);
double _f(double x) => (_f32..[0] = x)[0];
List<List<double>> _m32(List<List<double>> m) => [
  for (final r in m) [for (final v in r) _f(v)],
];
List<double> _mul(List<List<double>> m, List<double> v) => [
  for (final r in m) r[0] * v[0] + r[1] * v[1] + r[2] * v[2],
];
List<double> _mul32(List<List<double>> m, List<double> v) => [
  for (final r in m)
    _f(_f(_f(r[0] * v[0]) + _f(r[1] * v[1])) + _f(r[2] * v[2])),
];
List<List<double>> _matmul(List<List<double>> a, List<List<double>> b) => [
  for (var i = 0; i < 3; i++)
    [
      for (var j = 0; j < 3; j++)
        a[i][0] * b[0][j] + a[i][1] * b[1][j] + a[i][2] * b[2][j],
    ],
];
List<List<double>> _inv3(List<List<double>> m) {
  final [a, b, c] = m[0];
  final [d, e, f] = m[1];
  final [g, h, i] = m[2];
  final det = a * (e * i - f * h) - b * (d * i - f * g) + c * (d * h - e * g);
  return [
    [(e * i - f * h) / det, (c * h - b * i) / det, (b * f - c * e) / det],
    [(f * g - d * i) / det, (a * i - c * g) / det, (c * d - a * f) / det],
    [(d * h - e * g) / det, (b * g - a * h) / det, (a * e - b * d) / det],
  ];
}

final _oklabToLms = _m32(const [
  [0.99999999845051981432, 0.39633779217376785678, 0.21580375806075880339],
  [1.0000000088817607767, -0.1055613423236563494, -0.063854174771705903402],
  [1.0000000546724109177, -0.089484182094965759684, -1.2914855378640917399],
]);
final _lmsToXyzD65 = _m32(const [
  [1.2268798758459243, -0.5578149944602171, 0.2813910456659647],
  [-0.0405757452148008, 1.1122868032803170, -0.0717110580655164],
  [-0.0763729366746601, -0.4214933324022432, 1.5869240198367816],
]);
final _xyzD65ToD50 = () {
  const bradford = [
    [0.8951, 0.2664, -0.1614],
    [-0.7502, 1.7135, 0.0367],
    [0.0389, -0.0685, 1.0296],
  ];
  const wx = 0.3127, wy = 0.3290;
  final src = _mul(bradford, [wx / wy, 1, (1 - wx - wy) / wy]);
  final dst = _mul(bradford, const [0.96422, 1.0, 0.82521]);
  final scale = [
    [dst[0] / src[0], 0.0, 0.0],
    [0.0, dst[1] / src[1], 0.0],
    [0.0, 0.0, dst[2] / src[2]],
  ];
  return _m32(_matmul(_inv3(bradford), _matmul(scale, bradford)));
}();
final _xyzD50ToLinSrgb = _m32(
  _inv3(const [
    [0.436065674, 0.385147095, 0.143066406],
    [0.222488403, 0.716873169, 0.060607910],
    [0.013916016, 0.097076416, 0.714096069],
  ]),
);
final _linSrgbToLms = _inv3(
  _matmul(_xyzD50ToLinSrgb, _matmul(_xyzD65ToD50, _lmsToXyzD65)),
);
final _lmsToOklab = _inv3(_oklabToLms);

double _linearToSrgb(double c) {
  final x = c.abs();
  final v = x <= 0.0031308 ? 12.92 * x : 1.055 * math.pow(x, 1 / 2.4) - 0.055;
  return _f(c < 0 ? -v : v);
}

List<double> _toOklab(int argb) {
  final rgb = [
    _srgbToLinear(((argb >> 16) & 255) / 255),
    _srgbToLinear(((argb >> 8) & 255) / 255),
    _srgbToLinear((argb & 255) / 255),
  ];
  return _mul(_lmsToOklab, [
    for (final v in _mul(_linSrgbToLms, rgb)) _cbrt(v),
  ]);
}

int _fromOklab(List<double> lab, double alpha) {
  final lms = [
    for (final v in _mul32(_oklabToLms, [for (final x in lab) _f(x)]))
      _f(v * v * v),
  ];
  final lin = _mul32(
    _xyzD50ToLinSrgb,
    _mul32(_xyzD65ToD50, _mul32(_lmsToXyzD65, lms)),
  );
  int ch(double x) => (_linearToSrgb(x).clamp(0.0, 1.0) * 255).round();
  final a = (alpha * 255).round().clamp(0, 255);
  return (a << 24) | (ch(lin[0]) << 16) | (ch(lin[1]) << 8) | ch(lin[2]);
}

/// CSS Color 5 `color-mix()` of two sRGB colours in oklab or oklch
/// (premultiplied alpha, shorter hue). Returns 0xAARRGGBB.
int? raftMixColors(String space, int c1, double? p1, int c2, double? p2) {
  if (p1 == null && p2 == null) {
    p1 = 0.5;
    p2 = 0.5;
  } else if (p1 == null) {
    p1 = 1 - p2!;
  } else {
    p2 ??= 1 - p1;
  }
  final sum = p1 + p2;
  if (sum <= 0) return null;
  final alphaMult = math.min(sum, 1.0);
  final w1 = p1 / sum;
  final w2 = p2 / sum;
  final a1 = ((c1 >> 24) & 255) / 255;
  final a2 = ((c2 >> 24) & 255) / 255;
  final x = _toOklab(c1);
  final y = _toOklab(c2);
  final alpha = a1 * w1 + a2 * w2;
  if (alpha == 0) return 0;
  List<double> lab;
  if (space == 'oklch') {
    double chroma(List<double> v) => math.sqrt(v[1] * v[1] + v[2] * v[2]);
    final cx = chroma(x);
    final cy = chroma(y);
    final hx = cx < 4e-6 || a1 == 0 ? null : math.atan2(x[2], x[1]);
    final hy = cy < 4e-6 || a2 == 0 ? null : math.atan2(y[2], y[1]);
    var h1 = hx ?? hy ?? 0;
    var h2 = hy ?? hx ?? 0;
    if (h2 - h1 > math.pi) {
      h1 += 2 * math.pi;
    } else if (h1 - h2 > math.pi) {
      h2 += 2 * math.pi;
    }
    final l = (x[0] * a1 * w1 + y[0] * a2 * w2) / alpha;
    final c = (cx * a1 * w1 + cy * a2 * w2) / alpha;
    final h = h1 * w1 + h2 * w2;
    lab = [_f(l), _f(_f(c) * _f(math.cos(h))), _f(_f(c) * _f(math.sin(h)))];
  } else {
    lab = [
      for (var i = 0; i < 3; i++) (x[i] * a1 * w1 + y[i] * a2 * w2) / alpha,
    ];
  }
  return _fromOklab(lab, alpha * alphaMult);
}

// ---------------------------------------------------------- resolved style

/// Resolved style of one recipe slot for one variant combination and state.
///
/// [properties] holds the cascaded, `var()`-resolved CSS longhands (physical
/// sides, logical px) including custom properties. Typed getters project the
/// common properties onto Flutter types; lengths that come from tokens are
/// resolved through [tokens] when provided. [targets] holds pseudo-elements
/// (`::before`) and descendant rules (`& svg`, `:is(& *)[data-icon]`).
class RaftSlotStyle {
  RaftSlotStyle(this.properties, this.targets, this.classes, [this.tokens])
    : context = null;

  RaftSlotStyle.contextual(
    this.properties,
    this.targets,
    this.classes,
    this.tokens, {
    required this.context,
  });

  final RaftRecipeContext? context;

  /// Change a painted style without losing its recipe resolution diagnostics.
  RaftSlotStyle copyWith({
    Map<String, CssValue>? properties,
    Map<String, Map<String, CssValue>>? targets,
    List<String>? classes,
  }) => RaftSlotStyle.contextual(
    properties ?? this.properties,
    targets ?? this.targets,
    classes ?? this.classes,
    tokens,
    context: context,
  );

  final Map<String, CssValue> properties;
  final Map<String, Map<String, CssValue>> targets;

  /// Final class list after tailwind-variants + tailwind-merge (for tracing).
  final List<String> classes;
  final RaftTokenResolver? tokens;

  CssValue? operator [](String property) {
    final v = properties[property];
    return v is CssUnset ? null : v;
  }

  /// Style of a pseudo-element or descendant target, e.g. `::before`.
  RaftSlotStyle? target(String selector) {
    final t = targets[selector];
    return t == null
        ? null
        : RaftSlotStyle.contextual(
            t,
            const {},
            classes,
            tokens,
            context: context,
          );
  }

  RaftSlotStyle? get before => target('::before');
  RaftSlotStyle? get after => target('::after');

  // ------------------------------------------------------------ lengths

  /// Length in logical px. Token lengths resolve through [tokens]. Returns
  /// null for keywords (auto), percentages, em and unresolved calc().
  double? length(String property) => _px(this[property]);

  double? _px(CssValue? v) => switch (v) {
    CssNum(unit: 'px', :final value) => value,
    CssNum(unit: 'lh', :final value) =>
      lineHeightPx == null ? null : value * lineHeightPx!,
    CssNum(unit: '', value: 0) => 0,
    CssVar(:final token?, :final fallback) =>
      tokens?.number(token) ?? _px(fallback),
    CssCalc(:final expr) => _mathLength(expr),
    _ => null,
  };

  double? _mathLength(CssValue value) {
    if (value is CssNum && value.unit.isEmpty) return value.value;
    if (value is CssOp) {
      final a = _mathLength(value.a), b = _mathLength(value.b);
      if (a == null || b == null) return null;
      return switch (value.op) {
        '+' => a + b,
        '-' => a - b,
        '*' => a * b,
        '/' => b == 0 ? null : a / b,
        _ => null,
      };
    }
    return _px(value);
  }

  double? get width => length('width');
  double? get height => length('height');
  double? get minWidth => length('min-width');
  double? get minHeight => length('min-height');
  double? get maxWidth => length('max-width');
  double? get maxHeight => length('max-height');
  double? get rowGap => length('row-gap');
  double? get columnGap => length('column-gap');

  EdgeInsets _box(String prefix, [String suffix = '']) => EdgeInsets.fromLTRB(
    length('$prefix-left$suffix') ?? 0,
    length('$prefix-top$suffix') ?? 0,
    length('$prefix-right$suffix') ?? 0,
    length('$prefix-bottom$suffix') ?? 0,
  );

  EdgeInsets get padding => _box('padding');
  EdgeInsets get margin => _box('margin');

  /// Border widths; a side whose border-style is none/hidden (or unset) has
  /// a used width of 0, as in CSS.
  EdgeInsets get borderWidth {
    double side(String s) {
      final style = this['border-$s-style'];
      if (style == null ||
          (style is CssKeyword &&
              (style.value == 'none' || style.value == 'hidden'))) {
        return 0;
      }
      final w = this['border-$s-width'];
      if (w == null) return 3; // CSS initial 'medium'
      if (w is CssKeyword) {
        return switch (w.value) {
          'thin' => 1,
          'thick' => 5,
          _ => 3,
        };
      }
      return _px(w) ?? 0;
    }

    return EdgeInsets.fromLTRB(
      side('left'),
      side('top'),
      side('right'),
      side('bottom'),
    );
  }

  RaftColorRef? borderColorOf(String side) =>
      RaftColorRef.fromCss(this['border-$side-color']) ??
      (this['border-$side-width'] != null ? const RaftCurrentColor() : null);
  RaftColorRef? get borderColor => borderColorOf('top');

  /// Corner radii in px (null when no radius is declared).
  BorderRadius? get borderRadius {
    final keys = ['top-left', 'top-right', 'bottom-right', 'bottom-left'];
    if (!keys.any((k) => properties.containsKey('border-$k-radius'))) {
      return null;
    }
    Radius r(String k) => Radius.circular(length('border-$k-radius') ?? 0);
    return BorderRadius.only(
      topLeft: r('top-left'),
      topRight: r('top-right'),
      bottomRight: r('bottom-right'),
      bottomLeft: r('bottom-left'),
    );
  }

  // -------------------------------------------------------------- colours

  RaftColorRef? get color => RaftColorRef.fromCss(this['color']);
  RaftColorRef? get backgroundColor =>
      RaftColorRef.fromCss(this['background-color']);
  RaftColorRef? get outlineColor => RaftColorRef.fromCss(this['outline-color']);

  // -------------------------------------------------------- typography

  double? get fontSize => length('font-size');

  FontWeight? get fontWeight {
    final v = this['font-weight'];
    final n = switch (v) {
      CssNum(:final value) => value,
      CssVar(:final token?) => tokens?.number(token),
      CssKeyword(value: 'bold') => 700.0,
      CssKeyword(value: 'normal') => 400.0,
      _ => null,
    };
    if (n == null) return null;
    final i = ((n / 100).round() - 1).clamp(0, FontWeight.values.length - 1);
    return FontWeight.values[i];
  }

  /// Font family from CSS: token families resolve via [RaftTokenResolver.fontFamily],
  /// otherwise the first literal family name.
  String? get fontFamily {
    final v = this['font-family'];
    if (v is CssVar && v.token != null) {
      final f = tokens?.fontFamily(v.token!);
      if (f != null) return f;
    }
    return fontFamilyFallback?.firstOrNull;
  }

  /// All literal family names of the declaration (fallback chain).
  List<String>? get fontFamilyFallback {
    var v = this['font-family'];
    if (v is CssVar) v = v.fallback;
    if (v == null) return null;
    final items = v is CssList ? v.items : [v];
    return [
      for (final x in items)
        switch (x) {
          CssString(:final value) => value,
          CssKeyword(:final value) => value,
          CssSeq(:final items) => items.join(' '),
          _ => x.toString(),
        },
    ];
  }

  /// Line height as a multiple of the font size (Flutter [TextStyle.height]).
  double? get lineHeight {
    final v = this['line-height'];
    if (v is CssNum && v.unit.isEmpty) return v.value;
    final px = _px(v);
    final fs = fontSize;
    return px != null && fs != null && fs > 0 ? px / fs : null;
  }

  /// Line height in px when declared in px.
  double? get lineHeightPx => _px(this['line-height']);

  /// Letter spacing in px (`em` values are multiplied by [fontSize]).
  double? get letterSpacing {
    final v = this['letter-spacing'];
    if (v is CssNum && v.unit == 'em') {
      final fs = fontSize;
      return fs == null ? null : v.value * fs;
    }
    return _px(v);
  }

  String? get textTransform => _kw('text-transform');

  // ------------------------------------------------------------- effects

  double? get opacity => switch (this['opacity']) {
    CssNum(unit: '%', :final value) => value / 100,
    CssNum(unit: '', :final value) => value,
    _ => null,
  };

  List<RaftShadowLayer> get boxShadow => raftShadowLayers(this['box-shadow']);

  double? get outlineWidth => length('outline-width');
  double? get outlineOffset => length('outline-offset');

  /// Uniform `scale` (x when x and y differ); `none` -> 1.
  double? get scale {
    final v = this['scale'];
    return switch (v) {
      CssNum(unit: '', :final value) => value,
      CssNum(unit: '%', :final value) => value / 100,
      CssKeyword(value: 'none') => 1,
      CssSeq(:final items) when items.first is CssNum =>
        (items.first as CssNum).unit == '%'
            ? (items.first as CssNum).value / 100
            : (items.first as CssNum).value,
      _ => null,
    };
  }

  /// `translate` in px; `none` -> Offset.zero; null for % or unresolved.
  Offset? get translate {
    final v = this['translate'];
    if (v is CssKeyword && v.value == 'none') return Offset.zero;
    final items = v is CssSeq
        ? v.items
        : (v == null ? const <CssValue>[] : [v]);
    if (items.isEmpty) return null;
    final x = _px(items[0]);
    final y = items.length > 1 ? _px(items[1]) : 0.0;
    return x == null || y == null ? null : Offset(x, y);
  }

  Duration? get transitionDuration {
    var v = this['transition-duration'];
    if (v is CssList) v = v.items.first;
    return v is CssNum && v.unit == 'ms'
        ? Duration(microseconds: (v.value * 1000).round())
        : null;
  }

  Curve? get transitionCurve {
    var v = this['transition-timing-function'];
    if (v is CssList) v = v.items.first;
    switch (v) {
      case CssFunction(name: 'cubic-bezier', :final args)
          when args.length == 4 && args.every((a) => a is CssNum):
        final n = [for (final a in args) (a as CssNum).value];
        return Cubic(n[0], n[1], n[2], n[3]);
      case CssKeyword(:final value):
        return switch (value) {
          'linear' => Curves.linear,
          'ease' => Curves.ease,
          'ease-in' => Curves.easeIn,
          'ease-out' => Curves.easeOut,
          'ease-in-out' => Curves.easeInOut,
          _ => null,
        };
      default:
        return null;
    }
  }

  // --------------------------------------------------------------- layout

  String? _kw(String p) => switch (this[p]) {
    CssKeyword(:final value) => value,
    _ => null,
  };
  String? get display => _kw('display');
  String? get position => _kw('position');
  String? get cursor => _kw('cursor');
  String? get overflowX => _kw('overflow-x');
  String? get overflowY => _kw('overflow-y');
  String? get pointerEvents => _kw('pointer-events');
  String? get visibility => _kw('visibility');
  String? get whiteSpace => _kw('white-space');
  int? get zIndex => switch (this['z-index']) {
    CssNum(:final value) => value.round(),
    _ => null,
  };

  // ------------------------------------------------------ Flutter helpers

  /// Text style from font/colour properties (unset values are inherited).
  TextStyle textStyle(RaftTokenResolver tokens, {Color? currentColor}) =>
      TextStyle(
        locale: tokens.textLocale,
        color: color?.resolve(tokens, currentColor: currentColor),
        fontFamily: fontFamily,
        fontFamilyFallback: fontFamilyFallback?.skip(1).toList(),
        fontSize: fontSize,
        fontWeight: fontWeight,
        height: lineHeight,
        letterSpacing: letterSpacing,
      );

  Border? border(RaftTokenResolver tokens, {Color? currentColor}) {
    final w = borderWidth;
    if (w == EdgeInsets.zero) return null;
    BorderSide side(String s, double width) => width <= 0
        ? BorderSide.none
        : BorderSide(
            width: width,
            color: (borderColorOf(s) ?? const RaftCurrentColor()).resolve(
              tokens,
              currentColor: currentColor,
            ),
          );
    return Border(
      top: side('top', w.top),
      right: side('right', w.right),
      bottom: side('bottom', w.bottom),
      left: side('left', w.left),
    );
  }

  BoxDecoration decoration(RaftTokenResolver tokens, {Color? currentColor}) =>
      RaftRecipeDecoration(
        cssGeometry: true,
        color: backgroundColor?.resolve(tokens, currentColor: currentColor),
        border: border(tokens, currentColor: currentColor),
        borderRadius: borderRadius,
        boxShadow: boxShadow.toBoxShadows(tokens, currentColor: currentColor),
      );

  @override
  String toString() =>
      'RaftSlotStyle(${properties.entries.where((e) => !e.key.startsWith('--')).map((e) => '${e.key}: ${e.value}').join('; ')})';
}

/// Parses a resolved `box-shadow` value into layers (zero transparent layers
/// such as Tailwind's `0 0 #0000` placeholders are dropped).
List<RaftShadowLayer> raftShadowLayers(CssValue? v) {
  if (v == null || v is CssUnset || (v is CssKeyword && v.value == 'none')) {
    return const [];
  }
  final layers = v is CssList ? v.items : [v];
  final out = <RaftShadowLayer>[];
  for (final layer in layers) {
    final items = (layer is CssSeq ? layer.items : [layer])
        .where((x) => !(x is CssSeq && x.items.isEmpty))
        .toList();
    final zero = items.every(
      (x) =>
          (x is CssNum && x.value == 0) ||
          (x is CssColor && (x.argb >>> 24) == 0),
    );
    if (zero) continue;
    if (layer is CssVar && layer.token != null) {
      out.add(RaftTokenShadow(TokenRef(layer.token!)));
      continue;
    }
    if (layer is CssKeyword && layer.value == 'none') continue;
    final inset = items.any((x) => x is CssKeyword && x.value == 'inset');
    final lengths = [
      for (final x in items)
        if (x is CssNum) x.unit == 'px' || x.value == 0 ? x.value : null,
    ];
    final colorNode = items
        .where((x) => x is! CssNum && !(x is CssKeyword && x.value == 'inset'))
        .firstOrNull;
    double at(int i) => i < lengths.length ? (lengths[i] ?? 0) : 0;
    out.add(
      RaftLiteralShadow(
        inset: inset,
        offset: Offset(at(0), at(1)),
        blur: at(2),
        spread: at(3),
        color: RaftColorRef.fromCss(colorNode) ?? const RaftCurrentColor(),
      ),
    );
  }
  return out;
}

// ------------------------------------------------------------ packed tables

/// Base class for generated typed recipe style objects.
abstract class RaftRecipeSlots {
  const RaftRecipeSlots(this._slots, this._names);
  final List<RaftSlotStyle> _slots;
  final List<String> _names;

  @protected
  RaftSlotStyle slotAt(int index) => _slots[index];

  Map<String, RaftSlotStyle> get slots => Map.fromIterables(_names, _slots);
}

/// Decoded Tailwind utility table and `@property` registrations.
final class RaftUtilityTable {
  RaftUtilityTable(this.utilities, this.registered)
    : engine = RaftRecipeEngine(utilities, registered);
  final List<RaftUtility> utilities;
  final Map<String, CssValue?> registered;
  final RaftRecipeEngine engine;
}

/// Compact runtime representation of a generated tailwind-variants recipe.
///
/// Each slot stores only the projected combination table over the subset of
/// [axes] that actually affects that slot, avoiding Cartesian blowup.
final class RaftCompiledRecipe {
  RaftCompiledRecipe._(
    this.engine,
    this.recipeName,
    this.slotNames,
    this.axes,
    this.bindings,
    this._lists,
    this._slotMasks,
    this._slotTables,
  );

  final RaftRecipeEngine engine;
  final String recipeName;
  final List<String> slotNames;
  final List<RaftRecipeAxis> axes;
  final List<RaftRecipePackBinding> bindings;
  final List<List<int>> _lists;
  final List<int> _slotMasks;
  final List<List<int>> _slotTables;

  List<RaftSlotStyle> eval(
    List<String?> values,
    RaftRecipeStates states,
    RaftTokenResolver? tokens,
  ) {
    final opts = [
      for (var k = 0; k < axes.length; k++) axes[k].optionIndex(values[k]),
    ];
    final cache = _generatedSlotTemplates[engine] ??=
        RaftLruCache<_SlotTemplateKey, RaftSlotStyle>(512);
    final props = Map<String, String?>.unmodifiable({
      for (var i = 0; i < axes.length; i++)
        axes[i].name:
            values[i] ?? (axes[i].allowsUnset ? null : axes[i].defaultValue),
    });
    final contextStates = RaftRecipeStates(
      Set.unmodifiable(states.flags),
      states.viewportWidth,
      states.viewportHeight,
      states.containerWidth,
    );
    return [
      for (var s = 0; s < slotNames.length; s++)
        _evalProjectedSlot(
          s,
          opts,
          cache,
          props,
          contextStates,
          states,
          tokens,
        ),
    ];
  }

  RaftSlotStyle _evalProjectedSlot(
    int slotIndex,
    List<int> opts,
    RaftLruCache<_SlotTemplateKey, RaftSlotStyle> cache,
    Map<String, String?> props,
    RaftRecipeStates contextStates,
    RaftRecipeStates states,
    RaftTokenResolver? tokens,
  ) {
    final mask = _slotMasks[slotIndex];
    var projIdx = 0;
    for (var k = 0; k < axes.length; k++) {
      if ((mask & (1 << k)) != 0) {
        projIdx = projIdx * axes[k].optionCount + opts[k];
      }
    }
    final classes = _lists[_slotTables[slotIndex][projIdx]];
    return _bindRecipePack(
      _bindSlotTemplate(
        cache.putIfAbsent(
          _SlotTemplateKey(classes, states),
          () => engine.resolveSlot(classes, states),
        ),
        tokens,
      ),
      RaftRecipeContext(recipeName, slotNames[slotIndex], props, contextStates),
      bindings,
    );
  }

  Map<String, RaftSlotStyle> evalProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = eval([for (final a in axes) props[a.name]], states, tokens);
    return {for (var i = 0; i < slotNames.length; i++) slotNames[i]: s[i]};
  }
}

/// Shared LZ77-packed bundle of all generated recipes, decoded lazily per recipe.
final class RaftRecipeBundle {
  RaftRecipeBundle(this.engine, this._encoded);

  final RaftRecipeEngine engine;
  final String _encoded;

  late final _DecodedRecipeBundle _bundle = _decodeRecipeBundle(_encoded);
  late final List<RaftCompiledRecipe?> _recipes =
      List<RaftCompiledRecipe?>.filled(_bundle.names.length, null);
  late final Map<
    String,
    Map<String, RaftSlotStyle> Function(
      Map<String, String?> props, {
      RaftRecipeStates states,
      RaftTokenResolver? tokens,
    })
  >
  resolvers = Map.unmodifiable({
    for (var i = 0; i < _bundle.names.length; i++)
      _bundle.names[i]: (
        Map<String, String?> props, {
        RaftRecipeStates states = RaftRecipeStates.none,
        RaftTokenResolver? tokens,
      }) => at(i).evalProps(props, states: states, tokens: tokens),
  });

  RaftCompiledRecipe at(int index) =>
      _recipes[index] ??= _bundle.decodeAt(engine, index);
}

final class _DecodedRecipeBundle {
  _DecodedRecipeBundle(this.strs, this.names, this.offsets, this.buf);
  final List<String> strs;
  final List<String> names;
  final List<int> offsets;
  final Uint8List buf;

  RaftCompiledRecipe decodeAt(RaftRecipeEngine engine, int index) {
    final r = _BinReader(buf)..pos = offsets[index];
    final slotCount = r.u();
    final slotNames = List<String>.unmodifiable([
      for (var i = 0; i < slotCount; i++) strs[r.u()],
    ]);
    final axisCount = r.u();
    final axes = List<RaftRecipeAxis>.unmodifiable([
      for (var i = 0; i < axisCount; i++)
        () {
          final name = strs[r.u()];
          final vals = List<String>.unmodifiable([
            for (var j = r.u(); j > 0; j--) strs[r.u()],
          ]);
          final flags = r.byte();
          final def = (flags & 2) != 0 ? strs[r.u()] : null;
          return RaftRecipeAxis(name, vals, def, (flags & 1) != 0);
        }(),
    ]);
    final bindingCount = r.u();
    final bindings = bindingCount == 0
        ? const <RaftRecipePackBinding>[]
        : List<RaftRecipePackBinding>.unmodifiable([
            for (var i = 0; i < bindingCount; i++)
              () {
                final slot = strs[r.u()];
                final prop = strs[r.u()];
                final flags = r.byte();
                final kind = RaftRecipeTokenKind.values[flags & 3];
                final token = strs[r.u()];
                final target = (flags & 4) != 0 ? strs[r.u()] : 'self';
                final unit = (flags & 8) != 0 ? strs[r.u()] : 'px';
                final props = (flags & 16) != 0
                    ? Map<String, String>.unmodifiable({
                        for (var j = r.u(); j > 0; j--)
                          strs[r.u()]: strs[r.u()],
                      })
                    : const <String, String>{};
                final when = (flags & 32) != 0
                    ? List<String>.unmodifiable([
                        for (var j = r.u(); j > 0; j--) strs[r.u()],
                      ])
                    : const <String>[];
                final unless = (flags & 64) != 0
                    ? List<String>.unmodifiable([
                        for (var j = r.u(); j > 0; j--) strs[r.u()],
                      ])
                    : const <String>[];
                return RaftRecipePackBinding(
                  slot,
                  prop,
                  kind,
                  token,
                  target: target,
                  unit: unit,
                  props: props,
                  when: when,
                  unless: unless,
                );
              }(),
          ]);
    final palLen = r.u();
    final palette = List<int>.filled(palLen, 0);
    var prev = 0;
    for (var i = 0; i < palLen; i++) {
      prev += r.u();
      palette[i] = prev;
    }
    final lists = [
      for (var i = r.u(); i > 0; i--)
        [for (var j = r.u(); j > 0; j--) palette[r.u()]],
    ];
    final slotMasks = List<int>.filled(slotCount, 0);
    final slotTables = List<List<int>>.filled(slotCount, const []);
    for (var s = 0; s < slotCount; s++) {
      final mask = r.u();
      slotMasks[s] = mask;
      var size = 1;
      for (var k = 0; k < axes.length; k++) {
        if ((mask & (1 << k)) != 0) size *= axes[k].optionCount;
      }
      slotTables[s] = [for (var j = 0; j < size; j++) r.u()];
    }
    return RaftCompiledRecipe._(
      engine,
      names[index],
      slotNames,
      axes,
      bindings,
      lists,
      slotMasks,
      slotTables,
    );
  }
}

final class _BinReader {
  _BinReader(this.buf) : _bd = ByteData.sublistView(buf);
  final Uint8List buf;
  final ByteData _bd;
  var pos = 0;

  int byte() => buf[pos++];

  int u() {
    var v = 0;
    var shift = 0;
    while (true) {
      final b = buf[pos++];
      v |= (b & 0x7F) << shift;
      if (b < 0x80) return v;
      shift += 7;
    }
  }

  int s() {
    final v = u();
    return (v & 1) == 0 ? (v >>> 1) : -((v >>> 1) + 1);
  }

  int u32() {
    final v = _bd.getUint32(pos, Endian.big);
    pos += 4;
    return v;
  }

  double f64() {
    final v = _bd.getFloat64(pos, Endian.big);
    pos += 8;
    return v;
  }

  String str() {
    final len = u();
    final s = utf8.decode(buf.sublist(pos, pos + len));
    pos += len;
    return s;
  }
}

Uint8List _lzDecode(Uint8List src) {
  final r = _BinReader(src);
  final out = Uint8List(r.u());
  var op = 0;
  while (r.pos < src.length) {
    final b = r.byte();
    if (b < 0x80) {
      final len = b + 1;
      out.setRange(op, op + len, src, r.pos);
      r.pos += len;
      op += len;
    } else {
      int len;
      int dist;
      if (b < 0xC0) {
        len = ((b >> 3) & 7) + 3;
        dist = (((b & 7) << 8) | r.byte()) + 1;
      } else {
        len = (b & 0x3F) + 3;
        if (len == 66) len += r.u();
        dist = ((r.byte() << 8) | r.byte()) + 1;
      }
      for (var k = 0; k < len; k++) {
        out[op] = out[op - dist];
        op++;
      }
    }
  }
  return out;
}

/// Decodes a packed utility table emitted by `tool/recipes/lib/pack.mjs`.
RaftUtilityTable raftDecodeUtilityTable(String encoded) {
  final r = _BinReader(_lzDecode(base64Decode(encoded)));
  final strs = [for (var i = r.u(); i > 0; i--) r.str()];
  final valCount = r.u();
  final vals = <CssValue>[];
  for (var i = 0; i < valCount; i++) {
    vals.add(switch (r.byte()) {
      0 => CssNum(r.s().toDouble(), strs[r.u()]),
      1 => CssNum(r.f64(), strs[r.u()]),
      2 => CssKeyword(strs[r.u()]),
      3 => CssString(strs[r.u()]),
      4 => () {
        final argb = r.u32();
        final si = r.u();
        final src = si == 0 ? null : strs[si - 1];
        final paint = r.byte() == 1
            ? Color.from(
                alpha: r.f64(),
                red: r.f64(),
                green: r.f64(),
                blue: r.f64(),
              )
            : null;
        return CssColor(argb, src, paint);
      }(),
      5 => () {
        final name = strs[r.u()];
        final fi = r.u();
        final ti = r.u();
        return CssVar(
          name,
          fi == 0 ? null : vals[fi - 1],
          ti == 0 ? null : strs[ti - 1],
        );
      }(),
      6 => CssFunction(strs[r.u()], [
        for (var k = r.u(); k > 0; k--) vals[r.u()],
      ]),
      7 => CssCalc(vals[r.u()]),
      8 => CssOp(strs[r.u()], vals[r.u()], vals[r.u()]),
      9 => CssSeq([for (var k = r.u(); k > 0; k--) vals[r.u()]]),
      10 => CssList([for (var k = r.u(); k > 0; k--) vals[r.u()]]),
      11 => const CssSlash(),
      _ => const CssUnset(),
    });
  }
  final utilCount = r.u();
  final utilities = <RaftUtility>[];
  var prevName = Uint8List(0);
  for (var i = 0; i < utilCount; i++) {
    final pref = r.u();
    final suff = r.u();
    final cur = Uint8List(pref + suff);
    cur.setRange(0, pref, prevName);
    cur.setRange(pref, pref + suff, r.buf, r.pos);
    r.pos += suff;
    prevName = cur;
    final name = utf8.decode(cur);
    final order = r.s();
    final meta = r.u();
    final status = RaftUtilityStatus.values[meta & 3];
    final layerCount = meta >> 2;
    final layers = <RaftLayer>[];
    for (var li = 0; li < layerCount; li++) {
      final target = strs[r.u()];
      final spec = r.u();
      final atoms = [for (var a = r.u(); a > 0; a--) strs[r.u()]];
      final declCount = r.u();
      final decls = <RaftDecl>[];
      for (var di = 0; di < declCount; di++) {
        final prop = strs[r.u()];
        final vi = r.u();
        decls.add(RaftDecl(prop, vals[vi >> 1], (vi & 1) == 1));
      }
      layers.add(RaftLayer(target, atoms, spec, decls));
    }
    utilities.add(RaftUtility(name, order, status, layers));
  }
  final regCount = r.u();
  final registered = <String, CssValue?>{};
  for (var i = 0; i < regCount; i++) {
    final name = strs[r.u()];
    final vi = r.u();
    registered[name] = vi == 0 ? null : vals[vi - 1];
  }
  return RaftUtilityTable(
    List<RaftUtility>.unmodifiable(utilities),
    Map<String, CssValue?>.unmodifiable(registered),
  );
}

_DecodedRecipeBundle _decodeRecipeBundle(String encoded) {
  final buf = _lzDecode(base64Decode(encoded));
  final r = _BinReader(buf);
  final strs = [for (var i = r.u(); i > 0; i--) r.str()];
  final count = r.u();
  final names = List<String>.filled(count, '');
  final lengths = List<int>.filled(count, 0);
  for (var i = 0; i < count; i++) {
    names[i] = strs[r.u()];
    lengths[i] = r.u();
  }
  final offsets = List<int>.filled(count, 0);
  var off = r.pos;
  for (var i = 0; i < count; i++) {
    offsets[i] = off;
    off += lengths[i];
  }
  return _DecodedRecipeBundle(strs, names, offsets, buf);
}

/// Decodes a column-RLE integer matrix (used by generated CSS adapters).
List<List<int>> raftDecodeMatrix(String encoded, int cols) {
  final r = _BinReader(_lzDecode(base64Decode(encoded)));
  final rows = r.u();
  final out = List.generate(rows, (_) => List<int>.filled(cols, 0));
  for (var c = 0; c < cols; c++) {
    var row = 0;
    while (row < rows) {
      final run = r.u();
      final val = r.u();
      for (var k = 0; k < run; k++) {
        out[row++][c] = val;
      }
    }
  }
  return out;
}
