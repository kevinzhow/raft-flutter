import 'dart:math' as math;
import 'dart:ui' show ImageFilter, SemanticsRole;

import 'package:flutter/material.dart';

import '../agent_create_form.dart' show buildAgentDialog;
import '../components.dart';
import '../dialog_card.dart' show RaftModalBackdrop, RaftModalCardCap;
import '../dialog_slots.dart';
import '../dialog_surface.dart';
import '../dismiss_scope.dart';
import '../form_presentation.dart';
import '../icons.dart';
import '../localization.dart';
import '../panel_layout.dart' show RaftCssText, RaftPanelAction;
import '../raft/button.dart';
import '../recipe_surface.dart';
import '../recipes/alert_dialog.g.dart';
import '../recipes/button_variants.g.dart';
import '../recipes/dialog.g.dart';
import '../recipes/dialog_surface.g.dart';
import '../recipes/recipe_runtime.dart';
import '../recipes/web_dialog_card.g.dart';
import '../settings_layout.dart' show RaftSpace;
import '../stacked_actions.dart';
import '../tap_slop.dart';
import '../text_scaling.dart';
import '../theme.dart';
import '../tokens/tokens.dart' show RaftDesktopMetrics;

part 'dialog_card_parts.dart';
part 'dialog_shell_parts.dart';
part 'dialog_layout.dart';

enum RaftDialogSize { sm, md, lg, wide }

enum RaftDialogKind { dialog, alert }

/// Resolved slots shared by Dialog and AlertDialog parts.
class RaftDialogSlots {
  RaftDialogSlots._(
    this.overlay,
    this.content,
    this.header,
    this.body,
    this.footer,
    this.title,
    this.description,
  );

  factory RaftDialogSlots.of(
    BuildContext context, {
    RaftDialogKind kind = RaftDialogKind.dialog,
    RaftDialogSize size = RaftDialogSize.md,
    bool first = false,
    bool afterHeader = false,
    bool bar = false,
  }) {
    final t = RaftTokens.of(context), rt = t.recipeTokens;
    final states = t.recipeStates(
      responsive: true,
      extra: [
        if (first) 'first-child',
        // Supply only for an adjacent header sibling, not descendants.
        if (afterHeader)
          kind == RaftDialogKind.alert
              ? 'ancestor:data-slot=alert-dialog-header'
              : 'ancestor:data-slot=dialog-header',
      ],
    );
    RaftSlotStyle bind(RaftSlotStyle style, String slot) =>
        raftDialogSlot(t, style, slot);
    if (kind == RaftDialogKind.alert) {
      final s = RaftAlertDialogRecipe.resolve(states: states, tokens: rt);
      return RaftDialogSlots._(
        s.overlay,
        bind(s.content, 'content'),
        bind(s.header, 'header'),
        bind(s.body, 'body'),
        bind(s.footer, 'footer'),
        bind(s.title, 'title'),
        s.description,
      );
    }
    final slots = RaftDialogRecipe.resolveProps(
      {'size': size.name, 'bar': bar.toString()},
      states: states,
      tokens: rt,
    );
    return RaftDialogSlots._(
      slots['overlay']!,
      bind(slots['content']!, 'content'),
      bind(slots['header']!, 'header'),
      bind(slots['body']!, 'body'),
      bind(slots['footer']!, 'footer'),
      bind(slots['title']!, 'title'),
      slots['description']!,
    );
  }

  final RaftSlotStyle overlay,
      content,
      header,
      body,
      footer,
      title,
      description;
}

class _DialogScope extends InheritedWidget {
  const _DialogScope({
    required this.kind,
    required this.size,
    required this.bar,
    required super.child,
  });
  final RaftDialogKind kind;
  final RaftDialogSize size;
  final bool bar;

  static _DialogScope? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_DialogScope>();

  @override
  bool updateShouldNotify(_DialogScope old) =>
      kind != old.kind || size != old.size || bar != old.bar;
}

RaftDialogSlots _slots(BuildContext context) {
  final scope = _DialogScope.of(context);
  final part = context.dependOnInheritedWidgetOfExactType<_DialogPartScope>();
  return RaftDialogSlots.of(
    context,
    kind: scope?.kind ?? RaftDialogKind.dialog,
    size: scope?.size ?? RaftDialogSize.md,
    bar: scope?.bar ?? false,
    first: part?.first ?? false,
    afterHeader: part?.afterHeader ?? false,
  );
}

class _DialogPartScope extends InheritedWidget {
  const _DialogPartScope({
    super.key,
    required this.first,
    required this.afterHeader,
    required super.child,
  });
  final bool first, afterHeader;
  @override
  bool updateShouldNotify(_DialogPartScope old) =>
      first != old.first || afterHeader != old.afterHeader;
}

// Keep keyed children bound to their scope without reusing GlobalKeys.
class _DialogPartKey extends ValueKey<Key> {
  const _DialogPartKey(super.value);
}

class RaftDialog extends StatelessWidget {
  static Widget agent({
    Key? key,
    required String title,
    required List<Widget> children,
    VoidCallback? onClose,
    VoidCallback? onBackdrop,
    double? maxWidth,
    Key? surfaceKey,
    bool bare = false,
    bool plainCard = false,
    Widget? footer,
    double? footerGap,
  }) => buildAgentDialog(
    key: key,
    title: title,
    children: children,
    onClose: onClose,
    onBackdrop: onBackdrop,
    maxWidth: maxWidth,
    surfaceKey: surfaceKey,
    bare: bare,
    plainCard: plainCard,
    footer: footer,
    footerGap: footerGap,
  );

  const RaftDialog._({
    super.key,
    this.child,
    this.title,
    this.content,
    this.actions,
    this.size = RaftDialogSize.md,
    this.kind = RaftDialogKind.dialog,
    this.showClose = true,
    this.semanticLabel,
    this.contentKey,
    this.onClose,
    this.closeEnabled = true,
    this.maxWidth,
    this.bar = false,
    this.outlineClose = false,
    this.titleGlyph,
    this.footer,
    this.cardActions,
    this.sheetCommit,
    this.footerGap,
    this.description,
    this.pinFooterAtLargeText = false,
    bool card = false,
    bool shell = false,
    bool cssShellTitle = false,
  }) : _card = card,
       _shell = shell,
       _cssShellTitle = cssShellTitle,
       assert(!card || !pinFooterAtLargeText || cardActions == null),
       assert(
         card || shell || child != null || title != null || content != null,
       );

  const RaftDialog({
    Key? key,
    Widget? child,
    Object? title,
    Widget? content,
    List<Widget>? actions,
    RaftDialogSize size = RaftDialogSize.md,
    RaftDialogKind kind = RaftDialogKind.dialog,
    bool showClose = true,
    String? semanticLabel,
    Key? contentKey,
    VoidCallback? onClose,
    bool closeEnabled = true,
    double? maxWidth,
    bool bar = false,
    bool outlineClose = false,
  }) : this._(
         key: key,
         child: child,
         title: title,
         content: content,
         actions: actions,
         size: size,
         kind: kind,
         showClose: showClose,
         semanticLabel: semanticLabel,
         contentKey: contentKey,
         onClose: onClose,
         closeEnabled: closeEnabled,
         maxWidth: maxWidth,
         bar: bar,
         outlineClose: outlineClose,
       );

  const RaftDialog.card({
    Key? key,
    required String title,
    required VoidCallback onClose,
    required Widget child,
    double? maxWidth,
    RaftGlyph? titleGlyph,
    Widget? footer,
    Widget? sheetCommit,
    double? footerGap,
    bool pinFooterAtLargeText = false,
    Widget? actions,
    Key? contentKey,
    bool closeEnabled = true,
    bool showClose = true,
    String? description,
  }) : this._(
         key: key,
         card: true,
         title: title,
         onClose: onClose,
         child: child,
         maxWidth: maxWidth,
         titleGlyph: titleGlyph,
         footer: footer,
         sheetCommit: sheetCommit,
         footerGap: footerGap,
         pinFooterAtLargeText: pinFooterAtLargeText,
         cardActions: actions,
         contentKey: contentKey,
         closeEnabled: closeEnabled,
         showClose: showClose,
         description: description,
         semanticLabel: title,
       );

  const RaftDialog.shell({
    Key? key,
    required String title,
    bool cssTitle = false,
    required Widget? body,
    required List<Widget> footer,
    VoidCallback? onClose,
    double? maxWidth = 384,
    Key? surfaceKey,
    bool outlineClose = false,
  }) : this._(
         key: key,
         shell: true,
         cssShellTitle: cssTitle,
         title: title,
         content: body,
         actions: footer,
         onClose: onClose,
         closeEnabled: onClose != null,
         maxWidth: maxWidth,
         contentKey: surfaceKey,
         outlineClose: outlineClose,
         semanticLabel: title,
       );

  final bool _card, _shell, _cssShellTitle, outlineClose, pinFooterAtLargeText;
  final bool closeEnabled, bar, showClose;
  final String? description, semanticLabel;
  final double? maxWidth, footerGap;
  final RaftGlyph? titleGlyph;
  final Widget? footer, cardActions, sheetCommit, child, content;
  final Key? contentKey;
  final VoidCallback? onClose;
  final Object? title;
  final List<Widget>? actions;
  final RaftDialogSize size;
  final RaftDialogKind kind;

  @override
  Widget build(BuildContext context) {
    if (_shell) return _ShellDialogParts(dialog: this);
    if (_card) return _CardDialogParts(dialog: this);
    return _DialogScope(
      kind: kind,
      size: size,
      bar: bar,
      child: Builder(
        builder: (context) {
          final s = _slots(context);
          final media = MediaQuery.of(context);
          final available = Size(
            media.size.width,
            math.max(0, media.size.height - media.viewInsets.bottom),
          );
          final width =
              (_dialogLength(s.content['width'], available, horizontal: true) ??
                      available.width)
                  .clamp(0.0, maxWidth ?? s.content.maxWidth ?? 448.0)
                  .toDouble();
          final maxHeight = math.max(
            0.0,
            _dialogLength(s.content['max-height'], available) ??
                available.height,
          );
          final height = _dialogLength(s.content['height'], available);
          // Portal inherits document typography, never trigger's text decoration.
          final base = raftCssText
              .merge(Theme.of(context).textTheme.bodyMedium)
              .copyWith(decoration: TextDecoration.none);
          final gap = s.content.rowGap ?? 0;
          Widget body =
              child ??
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (title != null)
                    RaftDialogHeader(
                      title: title,
                      showClose: showClose && kind == RaftDialogKind.dialog,
                      onClose: onClose,
                      closeEnabled: closeEnabled,
                      outlineClose: outlineClose,
                    ),
                  if (content != null)
                    Flexible(child: RaftDialogBody(child: content!)),
                  if (actions != null && actions!.isNotEmpty)
                    RaftDialogFooter(children: actions!),
                ],
              );
          if (body is Column) {
            body = Column(
              key: body.key,
              mainAxisAlignment: body.mainAxisAlignment,
              mainAxisSize: body.mainAxisSize,
              crossAxisAlignment: body.crossAxisAlignment,
              textDirection: body.textDirection,
              verticalDirection: body.verticalDirection,
              textBaseline: body.textBaseline,
              spacing: body.spacing + gap,
              children: [
                for (var i = 0; i < body.children.length; i++)
                  _DialogPartScope(
                    key: body.children[i].key == null
                        ? null
                        : _DialogPartKey(body.children[i].key!),
                    first: i == 0,
                    afterHeader:
                        i > 0 && body.children[i - 1] is RaftDialogHeader,
                    child: body.children[i],
                  ),
              ],
            );
          }
          final contentChild = height == null
              ? body
              : SizedBox(height: math.min(height, maxHeight), child: body);
          return Center(
            child: Semantics(
              scopesRoute: true,
              namesRoute: true,
              role: kind == RaftDialogKind.alert
                  ? SemanticsRole.alertDialog
                  : SemanticsRole.dialog,
              explicitChildNodes: true,
              label:
                  semanticLabel ?? (title is String ? title as String : null),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: width,
                  maxHeight: maxHeight,
                ),
                child: SizedBox(
                  width: width,
                  child: Material(
                    type: MaterialType.transparency,
                    textStyle: base,
                    child: RaftTapSlopHost(
                      child: RaftDialogSurface(
                        key: contentKey,
                        surfaceStyle: s.content,
                        child: Material(
                          type: MaterialType.transparency,
                          child: contentChild,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class RaftAlertDialog extends StatelessWidget {
  const RaftAlertDialog({
    super.key,
    this.title,
    this.content,
    this.actions,
    this.child,
    this.semanticLabel,
  });
  final Object? title;
  final Widget? content;
  final List<Widget>? actions;
  final Widget? child;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => RaftDialog(
    kind: RaftDialogKind.alert,
    title: title,
    content: content,
    actions: actions,
    showClose: false,
    semanticLabel: semanticLabel,
    child: child,
  );
}

class RaftDialogHeader extends StatelessWidget {
  const RaftDialogHeader({
    super.key,
    this.title,
    this.showClose = true,
    this.trailing,
    this.onClose,
    this.closeEnabled = true,
    this.outlineClose = false,
    this.height,
  });
  final Object? title;
  final bool showClose, closeEnabled, outlineClose;
  final Widget? trailing;
  final VoidCallback? onClose;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context), s = _slots(context);
    final end =
        trailing ??
        (showClose
            ? RaftDialogClose(
                onPressed: onClose,
                enabled: closeEnabled,
                bar: _DialogScope.of(context)?.bar ?? false,
                outlined: outlineClose,
              )
            : null);
    return RaftRecipeBox(
      style: s.header,
      tokens: t.recipeTokens,
      height: height,
      child: Row(
        children: [
          Expanded(
            child: title is Widget
                ? DefaultTextStyle.merge(
                    style: s.title.text(t.recipeTokens),
                    child: title as Widget,
                  )
                : RaftDialogTitle(title?.toString() ?? ''),
          ),
          if (end != null) ...[SizedBox(width: s.header.columnGap ?? 12), end],
        ],
      ),
    );
  }
}

class RaftDialogTitle extends StatelessWidget {
  const RaftDialogTitle(this.text, {super.key, this.cssLineBox = false});
  final String text;
  final bool cssLineBox;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final style = _slots(context).title
        .text(t.recipeTokens, base: DefaultTextStyle.of(context).style);
    final value = raftText(context, text);
    return Semantics(
      header: true,
      child: cssLineBox
          ? RaftCssText(value, style: style)
          : Text(value, style: style),
    );
  }
}

class RaftDialogDescription extends StatelessWidget {
  const RaftDialogDescription(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Text(
      raftText(context, text),
      style: _slots(context).description
          .text(t.recipeTokens, base: DefaultTextStyle.of(context).style),
    );
  }
}

class RaftDialogBody extends StatelessWidget {
  const RaftDialogBody({super.key, required this.child, this.verticalPadding});
  final Widget child;
  final double? verticalPadding;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context), s = _slots(context).body;
    if (_DialogScope.of(context)?.bar ?? false) {
      return RaftRecipeBox(
        style: s,
        tokens: t.recipeTokens,
        clip: true,
        child: child,
      );
    }
    final pad = verticalPadding == null
        ? s.padding
        : s.padding.copyWith(top: verticalPadding, bottom: verticalPadding);
    return DefaultTextStyle.merge(
      style: s.text(t.recipeTokens),
      child: SingleChildScrollView(padding: pad, child: child),
    );
  }
}

class RaftDialogFooter extends StatelessWidget {
  const RaftDialogFooter({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return RaftRecipeBox(
      style: _slots(context).footer,
      tokens: t.recipeTokens,
      child: children.length == 1 && children.first is RaftDialogActions
          ? children.first
          : RaftDialogActions(children: children),
    );
  }
}

class RaftDialogActions extends StatelessWidget {
  const RaftDialogActions({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => RaftActionRow(
    children: children,
    gap: _slots(context).footer.columnGap ?? 0,
  );
}

class RaftDialogClose extends StatelessWidget {
  const RaftDialogClose({
    super.key,
    this.onPressed,
    this.semanticLabel = 'Close',
    this.enabled = true,
    this.bar = false,
    this.outlined = false,
  }) : _product = false;
  const RaftDialogClose._product({this.onPressed, this.enabled = true})
    : semanticLabel = 'Close',
      bar = false,
      outlined = false,
      _product = true;
  final VoidCallback? onPressed;
  final String semanticLabel;
  final bool enabled, bar, outlined, _product;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context), rt = t.recipeTokens;
    final states = t.recipeStates(responsive: true);
    final product = RaftWebDialogCardRecipe.resolve(states: states, tokens: rt);
    final overrides = t.themeOverrides;
    final sized = overrides?.geometry.containsKey('size.dialogClose') == true;
    final barSize = !sized && t.desktop
        ? RaftDesktopMetrics.barButtonSize
        : null;
    final extent = sized
        ? null
        : barSize ??
              RaftButtonRecipe.resolve(
                variant: RaftButtonRecipeVariant.ghost,
                size: RaftButtonRecipeSize.iconMd,
                states: states,
                tokens: rt,
              ).root.width;
    return RaftDialogCloseOutset(
      extent: extent,
      verticalOutset: bar && !_product ? 0 : -product.close.margin.top,
      endOutset: -product.close.margin.right,
      child: RaftButton(
        label: '',
        glyph: RaftGlyph.x,
        semanticLabel: raftText(context, semanticLabel),
        tooltip: raftText(context, semanticLabel),
        uiVariant:
            outlined || t.option('dialog.close', or: 'ghost') == 'outline'
            ? RaftButtonVariant.outline
            : RaftButtonVariant.ghost,
        uiSize: _product ? RaftButtonSize.iconSm : RaftButtonSize.iconMd,
        physicalHeight: barSize,
        visualWidth: barSize,
        styleBuilder: barSize == null
            ? null
            : (context, state, style) => style.copyWith(
                properties: {
                  ...style.properties,
                  for (final c in const [
                    'top-left',
                    'top-right',
                    'bottom-left',
                    'bottom-right',
                  ])
                    'border-$c-radius': const CssNum(
                      RaftDesktopMetrics.barButtonRadius,
                      'px',
                    ),
                },
              ),
        metricsKey: sized ? 'dialogClose' : null,
        glyphSize:
            overrides?.geometry['size.dialogCloseGlyph'] ??
            (_product ? product.glyph.width : null) ??
            t.size('size.dialogCloseGlyph', fallback: 18),
        foreground:
            overrides?.colors.containsKey('foreground-dialog-close') == true
            ? t.colors['foreground-dialog-close']
            : null,
        onPressed: enabled
            ? onPressed ?? () => Navigator.of(context).maybePop()
            : null,
      ),
    );
  }
}

class RaftGlyphButton extends StatelessWidget {
  const RaftGlyphButton({
    super.key,
    required this.glyph,
    required this.semanticLabel,
    this.onPressed,
    this.tone = RaftButtonRecipeVariant.ghost,
    this.size = RaftButtonRecipeSize.iconSm,
    this.glyphSize,
    this.tooltip,
  });
  final RaftGlyph glyph;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final RaftButtonRecipeVariant tone;
  final RaftButtonRecipeSize size;
  final double? glyphSize;
  final String? tooltip;

  @override
  Widget build(BuildContext context) => RaftButton(
    glyph: glyph,
    tone: tone,
    size: size,
    glyphSize: glyphSize,
    semanticLabel: semanticLabel,
    tooltip: tooltip,
    onPressed: onPressed,
  );
}

class RaftDialogRoute<T> extends PopupRoute<T> {
  RaftDialogRoute({
    required this.builder,
    required this.capturedThemes,
    this.dismissible = true,
    this.label,
    this.overModal = false,
    this.nestedBackdrop,
    this.motionDuration = const Duration(milliseconds: 150),
    this.modal = false,
    this.browserBackdropBlend = false,
    super.settings,
  }) : super(traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop);

  final WidgetBuilder builder;
  final CapturedThemes capturedThemes;
  final bool dismissible, overModal, modal, browserBackdropBlend;
  final bool? nestedBackdrop;
  final String? label;
  final Duration motionDuration;

  static final List<RaftDialogRoute<dynamic>> _live = [];

  bool get nested =>
      nestedBackdrop ??
      (overModal ||
          _live.where((r) => r.navigator == navigator).toList().indexOf(this) >
              0);

  @override
  void install() {
    super.install();
    _live.add(this);
  }

  @override
  void dispose() {
    _live.remove(this);
    super.dispose();
  }

  @override
  Color? get barrierColor => null;
  @override
  bool get barrierDismissible => !modal && dismissible;
  @override
  String? get barrierLabel => label ?? 'Dismiss';
  @override
  Duration get transitionDuration => motionDuration;

  @override
  Widget buildModalBarrier() => modal
      ? const SizedBox.shrink()
      : RaftDialogBarrier(
          animation: animation!,
          dismissible: dismissible,
          label: barrierLabel,
          capturedThemes: capturedThemes,
          overModal: overModal,
          nested: nested,
          browserBackdropBlend: browserBackdropBlend,
        );

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final modalContent = Material(
      type: MaterialType.transparency,
      child: Builder(builder: builder),
    );
    return capturedThemes.wrap(
      // Escape closes Dialog/AlertDialog even when pointer scrim dismiss is off.
      RaftDismissScope(
        child: modal
            ? (nested ? RaftDialogNested(child: modalContent) : modalContent)
            : DisplayFeatureSubScreen(
                child: SafeArea(child: Builder(builder: builder)),
              ),
      ),
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (motionDuration == Duration.zero) return child;
    final curved = animation.drive(CurveTween(curve: Curves.easeOut));
    return FadeTransition(
      opacity: curved,
      child: ScaleTransition(
        scale: Tween(begin: .98, end: 1.0).animate(curved),
        child: child,
      ),
    );
  }
}

class RaftDialogBarrier extends StatelessWidget {
  const RaftDialogBarrier({
    required this.animation,
    required this.dismissible,
    required this.label,
    required this.capturedThemes,
    this.overModal = false,
    this.nested = false,
    this.browserBackdropBlend = false,
  });
  final bool overModal, nested, browserBackdropBlend, dismissible;
  final Animation<double> animation;
  final String? label;
  final CapturedThemes capturedThemes;

  @override
  Widget build(BuildContext context) => capturedThemes.wrap(
    Builder(
      builder: (context) {
        final t = RaftTokens.of(context);
        final blur = t.size('blur.dialogBackdrop', fallback: 0);
        final color = RaftDialogBackdrop.overlayOf(
          context,
          nested: nested,
        ).backgroundColor?.resolve(t.recipeTokens);
        final opaqueBlend =
            browserBackdropBlend &&
            color != null &&
            color.r == 0 &&
            color.g == 0 &&
            color.b == 0 &&
            color.a > 0 &&
            color.a < 1;
        Widget layer = opaqueBlend
            ? const SizedBox.expand()
            : RaftDialogBackdrop(
                nested: nested,
                child: const SizedBox.expand(),
              );
        ImageFilter? filter = blur > 0
            ? ImageFilter.blur(sigmaX: blur, sigmaY: blur)
            : null;
        if (opaqueBlend) {
          final scale = (256 - (color.a * 255).round()) / 256;
          // Match Chromium's black source-over byte truncation.
          const bias = -0.5 + 1 / 1024;
          final m = List<double>.filled(20, 0)
            ..[0] = scale
            ..[4] = bias
            ..[6] = scale
            ..[9] = bias
            ..[12] = scale
            ..[14] = bias
            ..[18] = 1;
          final dim = ColorFilter.matrix(m);
          filter = filter == null
              ? dim
              : ImageFilter.compose(outer: dim, inner: filter);
        }
        if (filter != null) {
          layer = BackdropFilter(filter: filter, child: layer);
        }
        return FadeTransition(
          opacity: animation.drive(CurveTween(curve: Curves.easeOut)),
          child: Semantics(
            label: dismissible ? label : null,
            button: dismissible,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: dismissible
                  ? () => Navigator.of(context).maybePop()
                  : null,
              child: layer,
            ),
          ),
        );
      },
    ),
  );
}

Future<T?> showRaftDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  bool useRootNavigator = true,
  String? barrierLabel,
  RouteSettings? routeSettings,
  bool overModal = false,
  bool? nestedBackdrop,
  bool modal = false,
  bool browserBackdropBlend = false,
}) {
  final navigator = Navigator.of(context, rootNavigator: useRootNavigator);
  return navigator.push(
    RaftDialogRoute<T>(
      builder: builder,
      dismissible: barrierDismissible,
      label: barrierLabel,
      overModal: overModal,
      nestedBackdrop: nestedBackdrop,
      modal: modal,
      browserBackdropBlend: browserBackdropBlend,
      motionDuration: Duration.zero,
      settings: routeSettings,
      capturedThemes: InheritedTheme.capture(
        from: context,
        to: navigator.context,
      ),
    ),
  );
}

Future<bool> showRaftAlertDialog({
  required BuildContext context,
  required String title,
  String? description,
  Widget? content,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
  bool destructive = false,
  bool barrierDismissible = true,
}) async =>
    await showRaftDialog<bool>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (context) => RaftAlertDialog(
        title: title,
        content:
            content ??
            (description == null ? null : RaftDialogDescription(description)),
        actions: [
          RaftButton(
            label: cancelLabel,
            tone: RaftButtonRecipeVariant.ghost,
            size: RaftButtonRecipeSize.lg,
            onPressed: () => Navigator.of(context).pop(false),
          ),
          RaftButton(
            label: confirmLabel,
            tone: destructive
                ? RaftButtonRecipeVariant.danger
                : RaftButtonRecipeVariant.accent,
            size: RaftButtonRecipeSize.lg,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
    ) ??
    false;
