import 'token_geometry.dart';
import 'hover_region.dart';
import 'covered_pane.dart';
import 'focus_visible.dart';

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'delegated_face.dart' show RaftMessageRowFillScope;
import 'design_primitives.dart';
import 'font_warm_up.dart';
import 'localization.dart';
import 'panel_layout.dart' show RaftCssText;
import 'message_header_mask.dart';
import 'message_body_trailing.dart';
import 'message_semantics.dart';
import 'message_touch_taps.dart';
import 'timeline_time_reveal.dart';
import 'pointer_intent.dart';
import 'viewport_breakpoints.dart';
import 'css_border.dart';
import 'text_scaling.dart' show RaftScaled;
import 'thread_outline_metrics.dart';
import 'theme.dart';
import 'tooltip.dart' show RaftTooltip;
import 'recipe_surface.dart'
    show RaftCssBoxDecoration, RaftRecipeBinding, RaftSlotPaint;
import 'recipes/message_item.g.dart';
import 'raft/ui_tokens.dart';
import 'tokens/raft_tokens.g.dart' show RaftTypeStyle;

enum RaftMessageRowContext { main, thread }

enum RaftMessageFollowedBy { compact, group }

enum RaftMessageSizeTier {
  sm,
  md,
  lg;

  static RaftMessageSizeTier of(double bodyFontSize) => bodyFontSize <= 12
      ? sm
      : bodyFontSize >= 16
      ? lg
      : md;

  String get tokenKey => switch (this) {
    sm => 'sm',
    md => 'md',
    lg => 'lg',
  };

  static RaftTypeStyle? _slot(RaftTokens tokens, String name) =>
      tokens.themeOverrides == null ? tokens.typeSlot(name) : null;
  int get _step => switch (this) {
    sm => -1,
    md => 0,
    lg => 1,
  };

  double bodySizeFor(RaftTokens tokens) {
    final slot = _slot(tokens, 'body');
    if (slot != null) return slot.fontSize + 2 * _step;
    return tokens.size(
      'type.messageBody.$tokenKey.size',
      fallback: switch (this) {
        sm => 12,
        md => 14,
        lg => 16,
      },
    );
  }

  double bodyLineFor(RaftTokens tokens) {
    final slot = _slot(tokens, 'body');
    if (slot != null) return slot.lineHeight + 4 * _step;
    return tokens.size(
      'type.messageBody.$tokenKey.line',
      fallback: switch (this) {
        sm => 16,
        md => 20,
        lg => 24,
      },
    );
  }

  double nameFor(RaftTokens tokens) {
    final slot = _slot(tokens, 'subhead');
    if (slot != null) return slot.fontSize + 2 * _step;
    return tokens.size('type.messageSender.$tokenKey.size', fallback: name);
  }

  double nameLineFor(RaftTokens tokens) {
    final slot = _slot(tokens, 'subhead');
    if (slot != null) return slot.lineHeight + 2 * _step;
    return tokens.size('type.messageSender.$tokenKey.line', fallback: name);
  }

  double metaFor(RaftTokens tokens) {
    final slot = _slot(tokens, 'mono-meta');
    if (slot != null) return slot.fontSize + _step;
    return this == lg
        ? tokens.size('type.messageMeta.lg.size', fallback: meta)
        : meta;
  }

  double metaLineFor(RaftTokens tokens) {
    final slot = _slot(tokens, 'mono-meta');
    if (slot != null) return slot.lineHeight + _step;
    return tokens.size('type.messageMeta.$tokenKey.line', fallback: 16);
  }

  double previewFor(RaftTokens tokens) => this == lg
      ? preview
      : tokens.size('type.messagePreview.$tokenKey.size', fallback: preview);
  double previewTimeFor(RaftTokens tokens) => this == md
      ? tokens.size('type.messagePreviewTime.md.size', fallback: previewTime)
      : previewTime;

  static RaftMessageSizeTier forDisplay(RaftTokens tokens, double size) =>
      matchingDisplay(tokens, size) ?? of(size);
  static RaftMessageSizeTier? matchingDisplay(RaftTokens tokens, double size) {
    for (final tier in values) {
      if (tier.bodySizeFor(tokens) == size) return tier;
    }
    return null;
  }

  double get name => switch (this) {
    sm => 12,
    md => 14,
    lg => 16,
  };

  double get meta => switch (this) {
    sm => 11,
    md => 12,
    lg => 14,
  };

  double get preview => switch (this) {
    sm => 11,
    md => 12.5,
    lg => 14,
  };

  double get previewTime => switch (this) {
    sm => 11,
    md => 11.5,
    lg => 13,
  };
}

class RaftMessageSizeScope extends InheritedWidget {
  const RaftMessageSizeScope({
    super.key,
    required this.tier,
    required super.child,
  });
  final RaftMessageSizeTier tier;
  static RaftMessageSizeTier of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<RaftMessageSizeScope>()
          ?.tier ??
      RaftMessageSizeTier.md;
  @override
  bool updateShouldNotify(RaftMessageSizeScope oldWidget) =>
      tier != oldWidget.tier;
}

@immutable
class RaftMessageRowRecipe {
  const RaftMessageRowRecipe(
    this.tokens, {
    required this.viewportWidth,
    this.rowContext = RaftMessageRowContext.main,
    this.continuation = false,
    this.followedBy,
    this.followsSystem = false,
    this.bodyEndsInCode = false,
    this.sizeTier = RaftMessageSizeTier.md,
    this.hovered = false,
    this.focused = false,
    this.popupOpen = false,
    this.highlighted = false,
    this.searchMatch = false,
    this.checked = false,
    this.devicePixelRatio = 1,
  });
  final RaftTokens tokens;
  final double viewportWidth;

  final double devicePixelRatio;
  final RaftMessageRowContext rowContext;
  final bool continuation, hovered, focused, popupOpen;
  final bool highlighted;

  final bool searchMatch, checked;

  final RaftMessageFollowedBy? followedBy;
  final bool followsSystem;

  final bool bodyEndsInCode;
  final RaftMessageSizeTier sizeTier;
  bool get mobile => viewportWidth < 768;
  bool get attention => hovered || popupOpen;
  bool get toolbarVisible => hovered || focused || popupOpen;
  double number(String name, double source) =>
      tokens.size(name, fallback: source);
  bool get trailingTime =>
      tokens.option('messageHeader.timePosition', or: 'trailing') == 'trailing';
  bool get baselineHeader => true;
  double get borderWidth => number('stroke.messageRow', 0);
  double get minimumHeight =>
      continuation ? 0 : number('size.messageRowMin', 0);

  EdgeInsets get margin => EdgeInsets.fromLTRB(
    number('space.messageRowMarginInline', 0),
    continuation ? 0 : number('space.messageRowMarginTop', 0),
    number('space.messageRowMarginInline', 0),
    number('space.messageRowMarginBottom', 0),
  );

  EdgeInsets get padding {
    final inline =
        rowContext == RaftMessageRowContext.thread && viewportWidth < 1024
        ? number('space.messageRowInlineThread', 8)
        : mobile
        ? number('space.messageRowInlineCompact', 8)
        : number('space.messageRowInline', 8);
    return EdgeInsets.fromLTRB(
      inline,
      continuation
          ? number('space.messageRowContinuationTop', 0)
          : mobile
          ? number('space.messageRowTopCompact', 8)
          : number('space.messageRowTop', 8),
      inline,
      continuation
          ? number('space.messageRowBottomCompact', 8)
          : followedBy == RaftMessageFollowedBy.compact
          ? mobile
                ? number('space.messageRowFollowedCompactBottomCompact', 8)
                : number('space.messageRowFollowedCompactBottom', 8)
          : followedBy == RaftMessageFollowedBy.group
          ? number('space.messageRowFollowedGroupBottom', 8)
          : mobile
          ? number('space.messageRowBottomCompact', 8)
          : number('space.messageRowBottom', 8),
    );
  }

  double get gutterWidth => mobile
      ? number('size.messageRowGutterCompact', 35)
      : number('size.messageRowGutter', 35);
  double get avatarExtent => sizeTier == RaftMessageSizeTier.lg
      ? number('size.messageRowAvatarLarge', 34)
      : number('size.messageRowAvatar', 35);
  double get avatarInset => math.max(0, (gutterWidth - avatarExtent) / 2);
  double get avatarTop => 2;
  double get gap => mobile ? number('space.messageRowGapCompact', 12) : 12;
  double get headerReserve => number('space.messageHeaderReserve', 0);
  double get headerGap => number('space.messageHeaderGap', 6);
  double get headerLine => sizeTier.nameLineFor(tokens);
  double get bodyGap => continuation
      ? 0
      : mobile
      ? number('space.messageHeaderAfterCompact', 1)
      : number('space.messageHeaderAfter', 1);
  double get bodyBottomGap => followedBy != null
      ? bodyEndsInCode
            ? 1
            : 0
      : continuation
      ? 0
      : mobile
      ? number('space.messageBodyBottomCompact', 0)
      : number('space.messageBodyBottom', 0);
  double get attachmentGap => number('space.messageAttachmentsTop', 8);

  bool trailingPixel({
    required bool attachments,
    required bool translation,
    required bool footer,
    required bool inlineReplies,
  }) {
    if (inlineReplies) return true;
    if (footer) return followedBy != null;
    if (translation) return false;
    return attachments && followedBy != null;
  }

  double get translationLine => 21;
  double get translationLift => 1;
  double get footerGap =>
      6; // Mounted MessageItemFooter overrides generic Elegant desktop mt10.
  bool get raftToolbar => true;
  double get toolbarTop => -(toolbarButtonExtent + 8) / 2;
  double get toolbarRight => 12;
  double get toolbarButtonExtent => tokens.desktop ? 34 : 28;
  double get toolbarButtonRadius => tokens.size(
    tokens.desktop ? 'radius.control' : 'radius.chip',
    fallback: tokens.desktop ? 8 : 6,
  );
  double get toolbarGap => 4;
  EdgeInsets get toolbarPadding => EdgeInsets.symmetric(
    horizontal: number('space.messageToolbarInline', 4),
    vertical: number('space.messageToolbarBlock', 4),
  );
  Color get background {
    if (highlighted || searchMatch || checked) {
      return tokens.colors['info-soft']!;
    }
    return attention ? tokens.colors['fill-subtle']! : Colors.transparent;
  }

  Color get border => Colors.transparent;
  TextStyle get body => TextStyle(
    locale: tokens.textLocale,
    fontFamily: tokens.headingFont,
    fontSize: sizeTier.bodySizeFor(tokens),
    height: sizeTier.bodyLineFor(tokens) / sizeTier.bodySizeFor(tokens),
    letterSpacing:
        sizeTier.bodySizeFor(tokens) *
        tokens.size('type.messageBody.tracking', fallback: -.01),
    color: tokens.colors['foreground-message'],
  );
  TextStyle get author => body.copyWith(
    fontSize: sizeTier.nameFor(tokens),
    height: sizeTier.nameLineFor(tokens) / sizeTier.nameFor(tokens),
    fontWeight: raftFontWeight(
      tokens.size('type.messageSender.weight', fallback: 600),
    ),
  );

  TextStyle get time => TextStyle(
    locale: tokens.textLocale,
    fontFamily: tokens.fontFamily('font.messageTime', or: 'mono'),
    fontFamilyFallback: tokens.fontFamilyFallback(
      'font.messageTime',
      or: 'mono',
    ),
    fontSize: sizeTier.metaFor(tokens),
    height: sizeTier.metaLineFor(tokens) / sizeTier.metaFor(tokens),
    letterSpacing: number('type.messageMeta.tracking', 0),
    color: tokens.colors['foreground-message-meta'],
  );
  TextStyle get modelLabelStyle {
    if (tokens.themeOverrides != null) return time;
    final rt = tokens.recipeTokens;
    final caption =
        RaftMessageItemRecipe.resolve(
          states: tokens.recipeStates(responsive: true),
          tokens: rt,
        ).meta.text(
          rt,
          base: TextStyle(
            fontFamily: tokens.bodyFont,
            fontFamilyFallback: tokens.fontFallback,
          ),
        );
    final size = caption.fontSize!;
    final step = sizeTier._step;
    return caption.copyWith(
      fontSize: size + step,
      height: (size * caption.height! + step) / (size + step),
    );
  }

  TextStyle get subtitleStyle => time.copyWith(
    fontFamily: tokens.fontFamily('font.messageSubtitle'),
    fontFamilyFallback: tokens.fontFamilyFallback('font.messageSubtitle'),
  );

  RaftTypeStyle get continuationClockSlot => tokens.typeSlot('mono-meta');

  double get continuationClockTop =>
      (sizeTier.bodyLineFor(tokens) - continuationClockSlot.lineHeight) / 2;
  TextStyle get continuationTime => raftToolbar
      ? TextStyle(
          locale: tokens.textLocale,
          fontFamily: tokens.monoFont,
          fontSize: continuationClockSlot.fontSize,
          height: continuationClockSlot.height,
          color: attention
              ? tokens.colors['foreground-hint']!
              : Colors.transparent,
        )
      : TextStyle(
          locale: tokens.textLocale,
          fontFamily: tokens.monoFont,
          fontSize: 10,
          height: 1,
          color: hovered
              ? (tokens.colors['foreground-placeholder']!)
              : Colors.transparent,
        );
  BoxDecoration get decoration => RaftCssBoxDecoration(
    color: background,
    border: Border.all(color: border, width: borderWidth),
    boxShadow: null,
  );
  BoxDecoration? get highlightRing => highlighted && !raftToolbar
      ? BoxDecoration(
          border: Border.all(
            color: tokens.colors['info']!.withValues(alpha: .5),
            width: 1,
          ),
        )
      : null;

  double toolbarWidthFor(int actions) {
    if (actions <= 0) return mobile ? 164 : 194;
    return actions * toolbarButtonExtent +
        (actions - 1) * toolbarGap +
        toolbarPadding.horizontal;
  }

  BoxDecoration get toolbarDecoration => raftToolbar
      ? BoxDecoration(
          color: tokens.popover,
          borderRadius: tokens.corner('radius.container', fallback: 10),
          boxShadow: [
            for (final layer in tokens.shadowLayers('shadow.float').reversed)
              if (!layer.inset) layer.toBoxShadow(),
          ],
        )
      : _legacyToolbarDecoration;

  BoxDecoration? get toolbarRing => raftToolbar
      ? BoxDecoration(
          borderRadius: tokens.corner('radius.container', fallback: 10),
          border: Border.all(color: tokens.colors['line-seam']!),
        )
      : null;
  BoxDecoration get _legacyToolbarDecoration => BoxDecoration(
    color: tokens.panel,
    border: Border.all(
      color: tokens.dark ? Colors.transparent : tokens.colors['line-muted']!,
      width: raftCssBorderWidth(.5, devicePixelRatio),
    ),
    borderRadius: BorderRadius.circular(8),
    boxShadow: (tokens.dark)
        ? tokens.shadows
        : const [BoxShadow(color: Color(0x120a0a09), offset: Offset(0, .5))],
  );
}

class RaftMessageBodyMargin extends InheritedWidget {
  const RaftMessageBodyMargin({
    super.key,
    required this.gap,
    required super.child,
  });
  final double gap;

  static double collapse(BuildContext context, double margin) {
    final scope = context
        .getInheritedWidgetOfExactType<RaftMessageBodyMargin>();
    return scope == null ? margin : (margin - scope.gap).clamp(0.0, margin);
  }

  @override
  bool updateShouldNotify(RaftMessageBodyMargin old) => gap != old.gap;
}

class RaftBodyTrailingBleed extends SingleChildRenderObjectWidget {
  const RaftBodyTrailingBleed({super.key, super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderTrailingBleed(_bleedOf(context));

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderTrailingBleed renderObject,
  ) => renderObject.bleed = _bleedOf(context);

  static double _bleedOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<RaftMessageBodyMargin>()?.gap ?? 0;
}

class _RenderTrailingBleed extends RenderProxyBox {
  _RenderTrailingBleed(this._bleed);
  double _bleed;
  set bleed(double value) {
    if (value == _bleed) return;
    _bleed = value;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    child.layout(constraints, parentUsesSize: true);
    size = Size(
      child.size.width,
      (child.size.height - _bleed).clamp(0.0, child.size.height),
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      child?.hitTest(result, position: position) ?? false;

  @override
  bool hitTestSelf(Offset position) => false;
}

class RaftMessageRow extends StatefulWidget {
  const RaftMessageRow({
    super.key,
    required this.author,
    required this.timestamp,
    required this.content,
    this.continuationTimestamp,
    this.timestampTooltip,
    this.avatar,
    this.metadata,
    this.subtitle,
    this.attachments,
    this.translation,
    this.footer,
    this.inlineReplies,
    this.readStatus,
    this.bodyTrailing,
    this.toolbar,
    this.selectionLeading,
    this.onAuthor,
    this.onAuthorMenu,
    this.onActions,
    this.onActionsAt,
    this.onTap,
    this.onTouchTap,
    this.onTouchDoubleTap,
    this.rowContext = RaftMessageRowContext.main,
    this.continuation = false,
    this.followedBy,
    this.followsSystem = false,
    this.bodyEndsInCode = false,
    this.sizeTier = RaftMessageSizeTier.md,
    this.coarsePointer = false,
    this.popupOpen = false,
    this.highlighted = false,
    this.searchMatch = false,
    this.checked = false,
    this.semanticsLabel,
    this.semanticsText = '',
    this.semanticsActions = const [],
  });
  final String author, timestamp;

  final String? continuationTimestamp;

  final String? timestampTooltip;
  final RaftMessageRowContext rowContext;

  final String? semanticsLabel;
  final String semanticsText;
  final List<RaftMessageSemanticsAction> semanticsActions;
  final Widget content;
  final Widget? avatar, metadata, attachments, footer, inlineReplies, toolbar;

  final Widget? readStatus;
  final Widget? bodyTrailing;

  final Widget? translation;

  final Widget? selectionLeading;
  final String? subtitle;
  final VoidCallback? onAuthor, onActions, onTap;

  final ValueChanged<Offset>? onAuthorMenu;

  final ValueChanged<Offset>? onActionsAt;

  final VoidCallback? onTouchTap;
  final ValueChanged<Offset>? onTouchDoubleTap;
  final bool continuation, coarsePointer, popupOpen, highlighted;

  final bool searchMatch, checked;

  final RaftMessageFollowedBy? followedBy;
  final bool followsSystem;

  final bool bodyEndsInCode;

  final RaftMessageSizeTier sizeTier;
  @override
  State<RaftMessageRow> createState() => _RaftMessageRowState();
}

class _RaftMessageRowState extends State<RaftMessageRow> {
  Widget _withBodyTrailing(Widget body) => widget.bodyTrailing == null
      ? body
      : RaftMessageBodyTrailing(body: body, trailing: widget.bodyTrailing!);

  bool hovered = false, toolbarHovered = false, focusWithin = false;
  bool scrollSuppressed = false;

  bool covered = false;

  bool get focused => focusWithin && RaftFocusVisible.shared.keyboard;
  bool secondaryDown = false;
  bool authorMenuHandled = false;
  final portal = OverlayPortalController();
  final toolbarKey = GlobalKey();
  final touchTaps = RaftMessageTouchTaps(onPressedChanged: (_) {});

  late final toolbarProxy = FocusNode(debugLabel: 'message toolbar')
    ..addListener(toolbarProxyChanged);
  final toolbarGroup = FocusNode(
    debugLabel: 'message toolbar actions',
    canRequestFocus: false,
    skipTraversal: true,
  );
  ScrollPosition? position, listeningPosition;
  double? listeningOffset;
  bool listeningScrollSignal = false;
  bool portalSyncQueued = false;
  bool tickerEnabled = true, portalMounted = false;
  final visibleFraction = ValueNotifier<double?>(null);
  bool get toolbarActive =>
      tickerEnabled &&
      !covered &&
      !scrollSuppressed &&
      !widget.coarsePointer &&
      widget.toolbar != null &&
      (hovered || toolbarHovered || focused || widget.popupOpen);

  @override
  void initState() {
    super.initState();
    RaftPointerIntent.install();
    RaftFocusVisible.shared.acquire();
    if (toolbarActive) portal.show();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    RaftFontWarmUp.schedule(context);
    position = Scrollable.maybeOf(context)?.position;
    tickerEnabled = TickerMode.valuesOf(context).enabled;
    final nowCovered = RaftCoveredPane.of(context);
    if (nowCovered && !covered) {
      hovered = toolbarHovered = false;
    }
    covered = nowCovered;
    syncPortal();
  }

  void syncPortal() {
    final active = toolbarActive;
    if (active != listeningScrollSignal) {
      listeningScrollSignal = active;
      if (active) {
        RaftPointerIntent.listenScroll(retireForScroll);
      } else {
        RaftPointerIntent.unlistenScroll(retireForScroll);
      }
    }
    final next = active ? position : null;
    if (!identical(next, listeningPosition)) {
      listeningPosition?.removeListener(scrollChanged);
      listeningPosition = next;
      listeningOffset = next?.pixels;
      listeningPosition?.addListener(scrollChanged);
    }
    if (active == portal.isShowing) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      if (portalSyncQueued) return;
      portalSyncQueued = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        portalSyncQueued = false;
        if (mounted) syncPortal();
      });
      return;
    }
    if (active) {
      portal.show();
    } else {
      portal.hide();
    }
  }

  void attentionChanged(VoidCallback update) {
    setState(update);
    syncPortal();
  }

  void focusModeChanged() {
    if (!mounted) return;
    attentionChanged(() {
      if (focused) scrollSuppressed = false;
    });
  }

  void retireForScroll() {
    if (!mounted || !toolbarActive) return;
    attentionChanged(() {
      hovered = false;
      toolbarHovered = false;
      scrollSuppressed = true;
    });
  }

  void scrollChanged() {
    final pixels = listeningPosition?.pixels;
    if (pixels == listeningOffset) return;
    listeningOffset = pixels;
    RaftPointerIntent.scrolled();
    retireForScroll();
  }

  @override
  void didUpdateWidget(covariant RaftMessageRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.coarsePointer) hovered = toolbarHovered = false;
    if (widget.toolbar == null) toolbarHovered = false;
    if (widget.popupOpen && !oldWidget.popupOpen) scrollSuppressed = false;
    syncPortal();
  }

  @override
  void dispose() {
    listeningPosition?.removeListener(scrollChanged);
    if (listeningScrollSignal) {
      RaftPointerIntent.unlistenScroll(retireForScroll);
    }
    if (focusWithin) RaftFocusVisible.shared.removeListener(focusModeChanged);
    RaftFocusVisible.shared.release();
    touchTaps.dispose();
    toolbarProxy.dispose();
    toolbarGroup.dispose();
    visibleFraction.dispose();
    super.dispose(); // OverlayPortal removes its owned overlay on unmount.
  }

  void toolbarProxyChanged() {
    if (!toolbarProxy.hasPrimaryFocus) return;
    Scrollable.ensureVisible(
      context,
      alignment: 1,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
    );
    if (scrollSuppressed) attentionChanged(() => scrollSuppressed = false);
    final backward = HardwareKeyboard.instance.isShiftPressed;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !toolbarProxy.hasPrimaryFocus) return;
      final actions = toolbarGroup.traversalDescendants.toList();
      if (actions.isNotEmpty) {
        (backward ? actions.last : actions.first).requestFocus();
      } else if (backward) {
        toolbarProxy.previousFocus(); // Every action is inert (pending row).
      } else {
        toolbarProxy.nextFocus();
      }
    });
  }

  Widget overlay(
    BuildContext overlayContext,
    OverlayChildLayoutInfo info,
    RaftMessageRowRecipe recipe,
  ) {
    var viewport = Offset.zero & info.overlaySize;
    final scrollBox = Scrollable.maybeOf(context)?.context.findRenderObject();
    final overlayBox = Overlay.of(context).context.findRenderObject();
    if (scrollBox is RenderBox &&
        scrollBox.hasSize &&
        overlayBox is RenderBox) {
      viewport = viewport.intersect(
        MatrixUtils.transformRect(
          scrollBox.getTransformTo(overlayBox),
          Offset.zero & scrollBox.size,
        ),
      );
    }
    final row = MatrixUtils.transformRect(
      info.childPaintTransform,
      Offset.zero & info.childSize,
    );
    if (!row.isFinite ||
        row.width <= 0 ||
        row.bottom <= viewport.top ||
        row.top >= viewport.bottom) {
      return const SizedBox.shrink();
    }
    return Positioned.fill(
      child: ClipRect(
        clipper: _MessageToolbarClip(viewport),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              top: row.top + recipe.toolbarTop,
              right: info.overlaySize.width - row.right + recipe.toolbarRight,
              child: RaftHoverRegion(
                onEnter: (_) {
                  if (!toolbarHovered) {
                    attentionChanged(() => toolbarHovered = true);
                  }
                },
                onExit: (_) {
                  if (toolbarHovered) {
                    attentionChanged(() => toolbarHovered = false);
                  }
                },
                child: ExcludeSemantics(
                  excluding: !recipe.toolbarVisible,
                  child: IgnorePointer(
                    ignoring: !recipe.toolbarVisible,
                    child: Opacity(
                      opacity: recipe.toolbarVisible ? 1 : 0,
                      child: Focus(
                        focusNode: toolbarGroup,
                        child: KeyedSubtree(
                          key: toolbarKey,
                          child: widget.toolbar!,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget portalBody(
    BuildContext context,
    RaftMessageRowRecipe recipe,
    Widget child,
  ) {
    if (widget.coarsePointer || widget.toolbar == null) {
      portalMounted = false;
      return child;
    }
    if (!portalMounted && toolbarActive && !portal.isShowing) portal.show();
    portalMounted = true;
    return Semantics(
      container: true,
      child: OverlayPortal.overlayChildLayoutBuilder(
        controller: portal,
        overlayChildBuilder: (context, info) => toolbarActive
            ? overlay(context, info, recipe)
            : const SizedBox.shrink(),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            child,
            ExcludeSemantics(
              child: Offstage(
                child: Focus(
                  focusNode: toolbarProxy,
                  skipTraversal: toolbarActive,
                  child: const SizedBox.shrink(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => DefaultTextHeightBehavior(
    textHeightBehavior: raftCssTextHeightBehavior,
    child: Builder(builder: buildContent),
  );

  ValueChanged<Offset>? get authorMenu => widget.onAuthorMenu == null
      ? null
      : (at) {
          authorMenuHandled = true;
          widget.onAuthorMenu!(at);
        };

  Widget buildContent(BuildContext context) {
    final recipe = RaftMessageRowRecipe(
      RaftTokens.of(context),
      viewportWidth: raftBreakpointWidth(context),
      rowContext: widget.rowContext,
      continuation: widget.continuation,
      followedBy: widget.followedBy,
      followsSystem: widget.followsSystem,
      bodyEndsInCode: widget.bodyEndsInCode,
      sizeTier: widget.sizeTier,
      hovered: !widget.coarsePointer && (hovered || toolbarHovered),
      focused: focused,
      popupOpen: widget.popupOpen,
      highlighted: widget.highlighted,
      searchMatch: widget.searchMatch,
      checked: widget.checked,
    );
    final railFill =
        widget.searchMatch && widget.rowContext == RaftMessageRowContext.thread
        ? RaftThreadOutlineGutter.maybeOf(context)?.end ?? 0.0
        : 0.0;
    final author = _AuthorMenuGesture(
      onMenu: authorMenu,
      longPress: true,
      child: RaftControl(
        key: const ValueKey('message-author'),
        onPressed: widget.onAuthor,
        inertWhenDisabled: true,
        kind: RaftControlKind.textLink,
        shadow: false,
        visualHeight: recipe.sizeTier.nameLineFor(recipe.tokens),
        minimumTargetSize: 0,
        padding: EdgeInsets.zero,
        child: Text(
          widget.author,
          maxLines: RaftScaled.grows(context) ? null : 1,
          overflow: RaftScaled.grows(context)
              ? TextOverflow.clip
              : TextOverflow.ellipsis,
          style: recipe.author,
        ),
      ),
    );
    final compact = widget.semanticsLabel != null;
    final gutterClock = widget.continuationTimestamp ?? widget.timestamp;
    final fullTimestamp = widget.timestampTooltip ?? widget.timestamp;
    final wrapHeader = RaftScaled.grows(context);
    final toolbar = widget.toolbar;
    final maskedWidth =
        recipe.raftToolbar &&
            recipe.toolbarVisible &&
            toolbar != null &&
            !widget.coarsePointer
        ? recipe.toolbarWidthFor(
            toolbar is RaftMessageToolbar ? toolbar.children.length : 0,
          )
        : null;
    Widget header = ClipRect(
      clipper: const _HeaderInlineClip(),
      clipBehavior: wrapHeader ? Clip.none : Clip.hardEdge,
      child: _MessageHeader(
        wrap: wrapHeader,
        lineHeight: recipe.headerLine,
        reserve: recipe.headerReserve,
        gap: recipe.headerGap,
        baseline: recipe.baselineHeader,
        trailing: recipe.trailingTime,
        hasMetadata: widget.metadata != null,
        hasSubtitle: widget.subtitle != null && widget.subtitle!.isNotEmpty,
        children: [
          author,
          if (widget.metadata != null)
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: 0),
              child: Align(
                widthFactor: 1,
                heightFactor: 1,
                alignment: Alignment.centerLeft,
                child: widget.metadata!,
              ),
            ),
          if (widget.subtitle != null && widget.subtitle!.isNotEmpty)
            RaftTooltip(
              message: widget.subtitle!,
              onlyWhenTruncated: true,
              excludeFromSemantics: true,
              child: RaftCssText(
                widget.subtitle!,
                maxLines: wrapHeader ? null : 1,
                overflow: wrapHeader
                    ? TextOverflow.clip
                    : TextOverflow.ellipsis,
                style: recipe.subtitleStyle,
              ),
            ),
          RaftCssText(
            widget.timestamp,
            maxLines: 1,
            softWrap: false,
            style: recipe.time,
          ),
        ],
      ),
    );
    header = RaftMessageHeaderMask(toolbarWidth: maskedWidth, child: header);
    touchTaps
      ..onTap = widget.onTouchTap
      ..onDoubleTap = widget.onTouchDoubleTap
      ..enabled = widget.onTouchTap != null || widget.onTouchDoubleTap != null
      ..listMoving = () =>
          Scrollable.maybeOf(context)?.position.isScrollingNotifier.value ??
          false;
    final row = Listener(
      onPointerMove: touchTaps.pointerMove,
      onPointerDown: (event) {
        touchTaps.pointerDown(event);
        authorMenuHandled = false;
        secondaryDown =
            widget.onActionsAt != null &&
            event.kind == PointerDeviceKind.mouse &&
            (event.buttons & kSecondaryMouseButton) != 0;
      },
      onPointerUp: (event) {
        touchTaps.pointerUp(event);
        if (!secondaryDown) return;
        secondaryDown = false;
        if (authorMenuHandled) {
          authorMenuHandled = false;
          return;
        }
        widget.onActionsAt?.call(event.position);
      },
      onPointerCancel: (event) {
        touchTaps.pointerCancel(event);
        secondaryDown = false;
      },
      child: Focus(
        canRequestFocus: false,
        includeSemantics: !compact,
        onFocusChange: (value) {
          if (focusWithin == value) return;
          if (value) {
            RaftFocusVisible.shared.addListener(focusModeChanged);
          } else {
            RaftFocusVisible.shared.removeListener(focusModeChanged);
          }
          attentionChanged(() {
            focusWithin = value;
            if (focused) scrollSuppressed = false;
          });
        },
        child: RaftHoverRegion(
          onEnter: (_) {
            if (!widget.coarsePointer &&
                !hovered &&
                RaftPointerIntent.movedSinceScroll) {
              attentionChanged(() {
                hovered = true;
                scrollSuppressed = false;
              });
            }
          },
          onHover: (event) {
            if (!widget.coarsePointer &&
                !hovered &&
                event.delta != Offset.zero) {
              attentionChanged(() {
                hovered = true;
                scrollSuppressed = false;
              });
            }
          },
          onExit: (_) {
            if (hovered) attentionChanged(() => hovered = false);
          },
          child: GestureDetector(
            excludeFromSemantics: compact,
            onTap: widget.onTap,
            onLongPressStart: widget.onActionsAt != null
                ? (d) {
                    touchTaps.longPressFired = true;
                    widget.onActionsAt!(d.globalPosition);
                  }
                : widget.onActions == null
                ? null
                : (_) {
                    touchTaps.longPressFired = true;
                    widget.onActions!();
                  },
            onSecondaryTapUp: widget.onActionsAt != null
                ? null
                : widget.onActions == null
                ? null
                : (_) => widget.onActions!(),
            behavior: HitTestBehavior.translucent,
            child: MetaData(
              metaData: raftMessageTapBoundary,
              child: Padding(
                padding: recipe.margin,
                child: Container(
                  constraints: BoxConstraints(minHeight: recipe.minimumHeight),
                  decoration: recipe.decoration,
                  foregroundDecoration:
                      recipe.highlightRing ?? const BoxDecoration(),
                  child: RaftMessageRowFillScope(
                    color: recipe.background,
                    child: portalBody(
                      context,
                      recipe,
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          if (railFill > 0)
                            PositionedDirectional(
                              end: -railFill - recipe.borderWidth,
                              top: -recipe.borderWidth,
                              bottom: -recipe.borderWidth,
                              width: railFill,
                              child: ColoredBox(color: recipe.background),
                            ),
                          Padding(
                            padding: recipe.padding,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (widget.selectionLeading != null) ...[
                                  Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: widget.selectionLeading,
                                  ),
                                  SizedBox(width: recipe.gap),
                                ],
                                SizedBox(
                                  width: recipe.gutterWidth,
                                  height: widget.continuation
                                      ? recipe.raftToolbar
                                            ? math.max(
                                                14,
                                                recipe.continuationClockTop +
                                                    MediaQuery.textScalerOf(
                                                      context,
                                                    ).scale(
                                                      recipe
                                                          .continuationClockSlot
                                                          .lineHeight,
                                                    ),
                                              )
                                            : math.max(
                                                14,
                                                4 +
                                                    MediaQuery.textScalerOf(
                                                      context,
                                                    ).scale(10),
                                              )
                                      : recipe.avatarExtent + recipe.avatarTop,
                                  child: widget.continuation
                                      ? Stack(
                                          clipBehavior: Clip.none,
                                          children: [
                                            Positioned(
                                              left: recipe.raftToolbar
                                                  ? null
                                                  : 0,
                                              right: recipe.raftToolbar ? 0 : 4,
                                              top: recipe.raftToolbar
                                                  ? recipe.continuationClockTop
                                                  : 0,
                                              bottom: recipe.raftToolbar
                                                  ? null
                                                  : 0,
                                              child: ExcludeSemantics(
                                                excluding: compact,
                                                child: RaftTooltip(
                                                  message: fullTimestamp,
                                                  enabled:
                                                      fullTimestamp !=
                                                      gutterClock,
                                                  excludeFromSemantics: compact,
                                                  child: recipe.raftToolbar
                                                      ? ConstrainedBox(
                                                          constraints:
                                                              BoxConstraints(
                                                                maxWidth:
                                                                    recipe
                                                                        .gutterWidth +
                                                                    recipe
                                                                        .padding
                                                                        .left,
                                                              ),
                                                          child: FittedBox(
                                                            fit: BoxFit
                                                                .scaleDown,
                                                            alignment: Alignment
                                                                .topRight,
                                                            child: Text(
                                                              gutterClock,
                                                              maxLines: 1,
                                                              softWrap: false,
                                                              style: recipe
                                                                  .continuationTime,
                                                            ),
                                                          ),
                                                        )
                                                      : Padding(
                                                          padding:
                                                              const EdgeInsets.only(
                                                                top: 4,
                                                              ),
                                                          child: FittedBox(
                                                            fit: BoxFit
                                                                .scaleDown,
                                                            alignment: Alignment
                                                                .topRight,
                                                            child: Text(
                                                              gutterClock,
                                                              maxLines: 1,
                                                              softWrap: false,
                                                              style: recipe
                                                                  .continuationTime,
                                                            ),
                                                          ),
                                                        ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        )
                                      : Padding(
                                          padding: EdgeInsets.only(
                                            top: recipe.avatarTop,
                                            left: recipe.avatarInset,
                                          ),
                                          child: OverflowBox(
                                            alignment: Alignment.topLeft,
                                            minWidth: recipe.avatarExtent,
                                            maxWidth: recipe.avatarExtent,
                                            minHeight: recipe.avatarExtent,
                                            maxHeight: recipe.avatarExtent,
                                            child: SizedBox.square(
                                              dimension: recipe.avatarExtent,
                                              child: ExcludeSemantics(
                                                excluding: compact,
                                                child: _AuthorMenuGesture(
                                                  onMenu: authorMenu,
                                                  child:
                                                      widget.avatar ??
                                                      const SizedBox.shrink(),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                ),
                                SizedBox(width: recipe.gap),
                                Expanded(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (!widget.continuation)
                                        ExcludeSemantics(
                                          excluding: compact,
                                          child: header,
                                        ),
                                      Padding(
                                        padding: EdgeInsets.only(
                                          top: recipe.bodyGap,
                                          bottom: recipe.bodyBottomGap,
                                        ),
                                        child: _withBodyTrailing(
                                          RaftMessageBodyMargin(
                                            gap: recipe.bodyGap,
                                            child: DefaultTextStyle.merge(
                                              style: recipe.body,
                                              child: compact
                                                  ? RaftMessageSemanticsScope(
                                                      visibleFraction:
                                                          visibleFraction,
                                                      child: widget.content,
                                                    )
                                                  : widget.content,
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (widget.attachments != null)
                                        Padding(
                                          padding: EdgeInsets.only(
                                            top:
                                                (recipe.attachmentGap -
                                                        recipe.bodyBottomGap)
                                                    .clamp(
                                                      0.0,
                                                      double.infinity,
                                                    ),
                                          ),
                                          child: widget.attachments!,
                                        ),
                                      if (widget.translation != null)
                                        Container(
                                          height: wrapHeader
                                              ? null
                                              : recipe.translationLine,
                                          constraints: wrapHeader
                                              ? BoxConstraints(
                                                  minHeight:
                                                      recipe.translationLine,
                                                )
                                              : null,
                                          child: Align(
                                            alignment: Alignment.centerLeft,
                                            child: Padding(
                                              padding: EdgeInsets.only(
                                                bottom: recipe.translationLift,
                                              ),
                                              child: widget.translation,
                                            ),
                                          ),
                                        ),
                                      if (widget.footer != null)
                                        Padding(
                                          padding: EdgeInsets.only(
                                            top:
                                                widget.attachments == null &&
                                                    widget.translation == null
                                                ? (recipe.footerGap -
                                                          recipe.bodyBottomGap)
                                                      .clamp(
                                                        0.0,
                                                        double.infinity,
                                                      )
                                                : recipe.footerGap,
                                          ),
                                          child: widget.footer!,
                                        ),
                                      if (widget.inlineReplies != null)
                                        RaftMessageSizeScope(
                                          tier: widget.sizeTier,
                                          child: widget.inlineReplies!,
                                        ),
                                      ?widget.readStatus,
                                      if (widget.readStatus == null &&
                                          recipe.trailingPixel(
                                            attachments:
                                                widget.attachments != null,
                                            translation:
                                                widget.translation != null,
                                            footer: widget.footer != null,
                                            inlineReplies:
                                                widget.inlineReplies != null,
                                          ))
                                        // ignore: raft_lints/off_grid_spacing -- Web `mb-px`
                                        const SizedBox(height: 1),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final revealed = RaftTimeRevealRow(
      time: gutterClock,
      timeStyle: RaftTypography.mono(
        recipe.tokens,
        size: 12,
        line: 16,
        color: recipe.tokens.ui.foregroundHint,
      ),
      timeTop: recipe.margin.top + recipe.padding.top + 2,
      child: row,
    );
    if (!compact) return revealed;
    return ValueListenableBuilder<double?>(
      valueListenable: visibleFraction,
      builder: (context, fraction, child) {
        final text = raftMessageSemanticsExcerpt(
          widget.semanticsText,
          fraction,
        );
        return RaftMessageRowSemantics(
          label: text.isEmpty
              ? widget.semanticsLabel!
              : '${widget.semanticsLabel}\n$text',
          actions: [
            for (final action in widget.semanticsActions) action.label,
            if (widget.onAuthor != null)
              raftFormat(context, 'Mention {name}', {'name': widget.author}),
          ],
          onAction: semanticsAction,
          onLongPress: widget.onActionsAt != null || widget.onActions != null
              ? semanticsLongPress
              : null,
          child: child,
        );
      },
      child: revealed,
    );
  }

  void semanticsAction(int index) {
    if (!mounted) return;
    final actions = widget.semanticsActions;
    if (index < actions.length) {
      actions[index].onInvoke(context);
    } else {
      widget.onAuthor?.call();
    }
  }

  void semanticsLongPress() {
    if (!mounted) return;
    if (widget.onActionsAt case final open?) {
      final box = context.findRenderObject();
      open(
        box is RenderBox && box.hasSize
            ? box.localToGlobal(box.size.center(Offset.zero))
            : Offset.zero,
      );
    } else {
      widget.onActions?.call();
    }
  }
}

class RaftMessageToolbar extends StatelessWidget {
  const RaftMessageToolbar({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    final recipe = RaftMessageRowRecipe(
      RaftTokens.of(context),
      viewportWidth: raftBreakpointWidth(context),
      devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
    );
    return Container(
      decoration: recipe.toolbarDecoration,
      foregroundDecoration: recipe.toolbarRing,
      padding: recipe.toolbarPadding,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(width: recipe.toolbarGap),
            children[i],
          ],
        ],
      ),
    );
  }
}

class RaftMessageToolbarAction extends StatefulWidget {
  const RaftMessageToolbarAction({
    super.key,
    required this.label,
    required this.icon,
    this.onPressed,
    this.active = false,
    this.popupOpen = false,
    this.pressed = false,
    this.tooltip,
    this.tooltipDelay,
    this.onRest,
    this.onTouchPressed,
  });
  final String label;
  final Widget icon;
  final VoidCallback? onPressed;
  final bool active, popupOpen;

  final bool pressed;

  final String? tooltip;
  final Duration? tooltipDelay;

  static const restDelay = Duration(milliseconds: 500);
  final VoidCallback? onRest;
  final VoidCallback? onTouchPressed;

  @override
  State<RaftMessageToolbarAction> createState() =>
      _RaftMessageToolbarActionState();
}

class _RaftMessageToolbarActionState extends State<RaftMessageToolbarAction> {
  Timer? rest;
  PointerDeviceKind? pressKind;

  void cancelRest() {
    rest?.cancel();
    rest = null;
  }

  @override
  void didUpdateWidget(covariant RaftMessageToolbarAction oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.popupOpen || widget.onRest == null) cancelRest();
  }

  @override
  void dispose() {
    cancelRest();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final metrics = RaftMessageRowRecipe(
      t,
      viewportWidth: raftBreakpointWidth(context),
    );
    final extent = metrics.toolbarButtonExtent;
    final onPressed = widget.onPressed;
    final custom =
        widget.tooltip != null ||
        widget.onRest != null ||
        widget.onTouchPressed != null;
    Widget control = RaftControl(
      onPressed: onPressed == null
          ? null
          : () {
              cancelRest();
              final touch = pressKind == PointerDeviceKind.touch;
              pressKind = null;
              (touch ? widget.onTouchPressed ?? onPressed : onPressed)();
            },
      tooltip: custom ? null : widget.label,
      semanticLabel: widget.label,
      visualHeight: extent,
      visualWidth: extent,
      minimumTargetSize: extent,
      padding: EdgeInsets.zero,
      shadow: true,
      recipe: _MessageActionRecipe(
        t,
        active: widget.active,
        popupOpen: widget.popupOpen,
        pressed: widget.pressed,
        radiusPx: metrics.toolbarButtonRadius,
      ),
      child: SizedBox.square(dimension: 16, child: widget.icon),
    );
    if (!custom) return control;
    control = Semantics(
      toggled: widget.pressed,
      child: Listener(
        onPointerDown: (event) {
          cancelRest();
          pressKind = event.kind;
        },
        onPointerCancel: (_) => pressKind = null,
        child: MouseRegion(
          onEnter: (event) {
            if (event.kind == PointerDeviceKind.touch ||
                widget.popupOpen ||
                widget.onRest == null) {
              return;
            }
            cancelRest();
            rest = Timer(RaftMessageToolbarAction.restDelay, () {
              rest = null;
              if (mounted) widget.onRest?.call();
            });
          },
          onExit: (_) => cancelRest(),
          child: control,
        ),
      ),
    );
    final tooltip = widget.tooltip;
    if (tooltip == null) return control;
    return RaftTooltip(
      message: tooltip,
      delay: widget.tooltipDelay,
      excludeFromSemantics: true,
      child: control,
    );
  }
}

class _MessageActionRecipe extends RaftControlRecipe {
  const _MessageActionRecipe(
    super.tokens, {
    required this.active,
    required this.popupOpen,
    this.pressed = false,
    this.radiusPx = 6,
  }) : super(variant: RaftControlVariant.ghost);
  final bool active, popupOpen, pressed;
  final double radiusPx;
  @override
  bool get transformsOnInteraction => false;
  @override
  BorderRadius get radius => BorderRadius.circular(radiusPx);
  @override
  Color get foreground => foregroundFor();
  @override
  Color foregroundFor({bool hovered = false}) =>
      tokens.colors[active ? 'foreground' : 'foreground-muted']!;
  @override
  Color backgroundFor({bool hovered = false}) {
    if (pressed) {
      final soft = tokens.ui['attention-soft'];
      return hovered && !popupOpen
          ? Color.alphaBlend(tokens.ui.fillPressed, soft)
          : soft;
    }
    return hovered || popupOpen
        ? tokens.colors['fill-pressed']!
        : Colors.transparent;
  }

  @override
  Color get focusRing => tokens.colors['primary-500']!;
  @override
  BorderSide side({bool hovered = false}) =>
      const BorderSide(color: Colors.transparent, width: 0);
  @override
  List<BoxShadow> shadows({
    bool hovered = false,
    bool pressed = false,
    bool focused = false,
  }) => focused ? tokens.focusShadows : const [];
}

class _MessageToolbarClip extends CustomClipper<Rect> {
  const _MessageToolbarClip(this.viewport);
  final Rect viewport;
  @override
  Rect getClip(Size size) => viewport;
  @override
  bool shouldReclip(covariant _MessageToolbarClip oldClipper) =>
      oldClipper.viewport != viewport;
}

class _HeaderInlineClip extends CustomClipper<Rect> {
  const _HeaderInlineClip();

  static const bleed = 64.0;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(0, -bleed, size.width, size.height + bleed);

  @override
  Rect getApproximateClipRect(Size size) => getClip(size);

  @override
  bool shouldReclip(covariant _HeaderInlineClip oldClipper) => false;
}

class _MessageHeader extends MultiChildRenderObjectWidget {
  const _MessageHeader({
    required super.children,
    required this.lineHeight,
    required this.reserve,
    required this.gap,
    required this.baseline,
    required this.trailing,
    required this.hasMetadata,
    required this.hasSubtitle,
    required this.wrap,
  });
  final double lineHeight, reserve, gap;
  final bool baseline, trailing;

  final bool hasMetadata, hasSubtitle;

  final bool wrap;
  @override
  RenderObject createRenderObject(BuildContext context) => _RenderMessageHeader(
    lineHeight,
    reserve,
    gap,
    baseline,
    trailing,
    hasMetadata,
    hasSubtitle,
    wrap,
  );
  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderMessageHeader renderObject,
  ) {
    renderObject.update(
      lineHeight,
      reserve,
      gap,
      baseline,
      trailing,
      hasMetadata,
      hasSubtitle,
      wrap,
    );
  }
}

class _HeaderParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderMessageHeader extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _HeaderParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _HeaderParentData> {
  _RenderMessageHeader(
    this.lineHeight,
    this.reserve,
    this.gap,
    this.baseline,
    this.trailing,
    this.hasMetadata,
    this.hasSubtitle,
    this.wrap,
  );
  double lineHeight, reserve, gap;
  bool baseline, trailing, hasMetadata, hasSubtitle;
  bool wrap;
  void update(
    double height,
    double inset,
    double spacing,
    bool alignBaseline,
    bool trailingClock,
    bool metadata,
    bool subtitle,
    bool wrapLines,
  ) {
    if (lineHeight == height &&
        reserve == inset &&
        gap == spacing &&
        baseline == alignBaseline &&
        trailing == trailingClock &&
        hasMetadata == metadata &&
        hasSubtitle == subtitle &&
        wrap == wrapLines) {
      return;
    }
    lineHeight = height;
    reserve = inset;
    gap = spacing;
    baseline = alignBaseline;
    trailing = trailingClock;
    hasMetadata = metadata;
    hasSubtitle = subtitle;
    wrap = wrapLines;
    markNeedsLayout();
  }

  List<int> _lineStarts(List<double> widths, double maxWidth) {
    final starts = <int>[0];
    var x = 0.0;
    for (var i = 0; i < widths.length; i++) {
      if (i > starts.last && x + widths[i] > maxWidth + 1e-6) {
        starts.add(i);
        x = 0;
      }
      x += widths[i] + gap;
    }
    return starts;
  }

  Size _wrapDryLayout(BoxConstraints constraints) {
    final children = getChildrenAsList();
    final loose = BoxConstraints(
      maxWidth: constraints.hasBoundedWidth
          ? constraints.maxWidth
          : double.infinity,
    );
    final sizes = [for (final child in children) child.getDryLayout(loose)];
    final width = constraints.hasBoundedWidth
        ? constraints.maxWidth
        : sizes.fold(0.0, (v, s) => v + s.width) +
              gap * (sizes.length - 1).clamp(0, sizes.length);
    final starts = _lineStarts([for (final s in sizes) s.width], width);
    var height = 0.0;
    for (var l = 0; l < starts.length; l++) {
      final end = l + 1 < starts.length ? starts[l + 1] : sizes.length;
      height += sizes
          .sublist(starts[l], end)
          .fold(0.0, (v, s) => v > s.height ? v : s.height);
    }
    return constraints.constrain(Size(width, height));
  }

  void _wrapLayout() {
    final children = getChildrenAsList();
    final loose = BoxConstraints(
      maxWidth: constraints.hasBoundedWidth
          ? constraints.maxWidth
          : double.infinity,
    );
    for (final child in children) {
      child.layout(loose, parentUsesSize: true);
    }
    final natural =
        children.fold(0.0, (v, c) => v + c.size.width) +
        gap * (children.length - 1).clamp(0, children.length);
    final width = constraints.hasBoundedWidth ? constraints.maxWidth : natural;
    final starts = _lineStarts([for (final c in children) c.size.width], width);
    var y = 0.0;
    for (var l = 0; l < starts.length; l++) {
      final end = l + 1 < starts.length ? starts[l + 1] : children.length;
      final line = children.sublist(starts[l], end);
      final height = line.fold(
        0.0,
        (v, c) => v > c.size.height ? v : c.size.height,
      );
      final baselines = [
        for (final child in line)
          child.getDistanceToBaseline(TextBaseline.alphabetic) ??
              child.size.height,
      ];
      final topBaseline = baselines.fold(0.0, (a, b) => a > b ? a : b);
      var x = 0.0;
      for (var i = 0; i < line.length; i++) {
        (line[i].parentData! as _HeaderParentData).offset = Offset(
          x,
          y +
              (baseline
                  ? topBaseline - baselines[i]
                  : (height - line[i].size.height) / 2),
        );
        x += line[i].size.width + gap;
      }
      y += height;
    }
    size = constraints.constrain(Size(width, y));
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _HeaderParentData) {
      child.parentData = _HeaderParentData();
    }
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    if (wrap) return _wrapDryLayout(constraints);
    final sizes = [
      for (final child in getChildrenAsList())
        child.getDryLayout(const BoxConstraints()),
    ];
    final height = sizes.fold(
      0.0,
      (value, size) => value > size.height ? value : size.height,
    );
    return constraints.constrain(
      Size(constraints.hasBoundedWidth ? constraints.maxWidth : 0, height),
    );
  }

  @override
  double computeMinIntrinsicHeight(double width) => wrap
      ? _wrapDryLayout(BoxConstraints(maxWidth: width)).height
      : lineHeight;
  @override
  double computeMaxIntrinsicHeight(double width) =>
      computeMinIntrinsicHeight(width);
  @override
  void performLayout() {
    if (wrap) {
      _wrapLayout();
      return;
    }
    final children = getChildrenAsList();
    const natural = BoxConstraints();
    final widths = <double>[];
    for (final child in children) {
      child.layout(natural, parentUsesSize: true);
      widths.add(child.size.width);
    }
    final last = children.length - 1;
    final modelIndex = hasMetadata ? 1 : null;
    final subtitleIndex = hasSubtitle ? (hasMetadata ? 2 : 1) : null;
    final tail = hasMetadata || hasSubtitle;
    final name = widths[0], clock = widths[last];
    final model = modelIndex == null ? 0.0 : widths[modelIndex];
    final subtitle = subtitleIndex == null ? 0.0 : widths[subtitleIndex];
    final tailGap = hasMetadata && hasSubtitle ? gap : 0.0;
    final tailNatural = model + tailGap + subtitle;
    final clusterNatural = name + (tail ? gap + tailNatural : 0);
    final width = constraints.hasBoundedWidth
        ? constraints.maxWidth
        : clusterNatural + gap + clock + reserve;
    final clusterAvailable = (width - reserve - gap - clock).clamp(
      0.0,
      double.infinity,
    );
    final cluster = clusterNatural < clusterAvailable
        ? clusterNatural
        : clusterAvailable;
    final tailWidth = tail
        ? (cluster - name - gap).clamp(0.0, tailNatural)
        : 0.0;
    void fit(int index, double natural, double available) {
      if (available < natural) {
        children[index].layout(
          BoxConstraints(maxWidth: available.clamp(0.0, double.infinity)),
          parentUsesSize: true,
        );
      }
    }

    fit(0, name, cluster);
    if (modelIndex != null) fit(modelIndex, model, tailWidth);
    if (subtitleIndex != null) {
      fit(subtitleIndex, subtitle, tailWidth - model - tailGap);
    }
    final clockX = trailing ? math.max(0.0, width - clock) : cluster + gap;
    final height = children.fold(
      0.0,
      (value, child) => value > child.size.height ? value : child.size.height,
    );
    size = constraints.constrain(Size(width, height));
    final baselines = [
      for (final child in children)
        child.getDistanceToBaseline(TextBaseline.alphabetic) ??
            child.size.height,
    ];
    final topBaseline = baselines.fold(0.0, (a, b) => a > b ? a : b);
    double xOf(int i) {
      if (i == 0) return 0;
      if (i == last) return clockX;
      if (i == modelIndex) return name + gap;
      return name + gap + model + tailGap;
    }

    for (var i = 0; i < children.length; i++) {
      final child = children[i];
      (child.parentData! as _HeaderParentData).offset = Offset(
        xOf(i),
        baseline
            ? topBaseline - baselines[i]
            : (size.height - child.size.height) / 2,
      );
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

class _AuthorMenuGesture extends StatefulWidget {
  const _AuthorMenuGesture({
    required this.onMenu,
    required this.child,
    this.longPress = false,
  });
  final ValueChanged<Offset>? onMenu;
  final bool longPress;
  final Widget child;

  @override
  State<_AuthorMenuGesture> createState() => _AuthorMenuGestureState();
}

class _AuthorMenuGestureState extends State<_AuthorMenuGesture> {
  bool secondaryDown = false;

  @override
  Widget build(BuildContext context) {
    final open = widget.onMenu;
    if (open == null) return widget.child;
    return Listener(
      onPointerDown: (event) => secondaryDown =
          event.kind == PointerDeviceKind.mouse &&
          (event.buttons & kSecondaryMouseButton) != 0,
      onPointerUp: (event) {
        if (!secondaryDown) return;
        secondaryDown = false;
        open(event.position);
      },
      onPointerCancel: (_) => secondaryDown = false,
      child: GestureDetector(
        behavior: HitTestBehavior.deferToChild,
        onLongPressStart: widget.longPress
            ? (details) => open(details.globalPosition)
            : null,
        child: widget.child,
      ),
    );
  }
}
