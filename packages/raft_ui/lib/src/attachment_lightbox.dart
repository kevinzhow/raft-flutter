import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'attachment_tokens.dart';
import 'design_primitives.dart' show RaftSpinner;
import 'icons.dart';
import 'indicators.dart';
import 'localization.dart';
import 'panel_layout.dart' show RaftPanelHeaderBar;
import 'raft/button.dart' show RaftButton, RaftButtonSize, RaftButtonVariant;
import 'raft/ui_tokens.dart';
import 'recipes/spinner.g.dart' show RaftSpinnerRecipeSize;
import 'reduced_motion.dart';
import 'shortcut_platform.dart';
import 'status_bar.dart';
import 'system_inset.dart';
import 'text_scaling.dart';
import 'theme.dart';
import 'tokens/tokens.dart' show RaftDesktopMetrics, RaftLight, RaftTypeScale;

const raftLightboxAsideWidth = 320.0;
const raftLightboxSmBreakpoint = 640.0;
const raftLightboxHeaderRow = 56.0;
const raftLightboxBackdrop = Color(0xBF000000);

Color raftLightboxBackdropOf(RaftTokens t) => t.colors['layer-backdrop']!;

class RaftFileTypeBadge extends StatelessWidget {
  const RaftFileTypeBadge({
    super.key,
    required this.filename,
    this.size = const Size(32, 16),
    this.headerLabel = false,
  });
  final String filename;
  final Size size;
  final bool headerLabel;

  @override
  Widget build(BuildContext context) {
    final component = AttachmentComponentRecipe(RaftTokens.of(context));
    final extension = filename.split('.').last.toUpperCase();
    final background = component.semantics.badgeBackground(extension);
    if (background == null) return const SizedBox.shrink();
    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: RaftScaled.extent(context, size.width, fontSize: 9),
        minHeight: RaftScaled.extent(context, size.height, fontSize: 9),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: background,
          border: component.badgeBorder,
          borderRadius: component.badgeRadius,
          boxShadow: component.badgeShadows,
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            extension,
            maxLines: 1,
            style: component.badgeLabel(extension),
          ),
        ),
      ),
    );
  }
}

class RaftLightboxIconAction extends StatelessWidget {
  const RaftLightboxIconAction({
    super.key,
    required this.glyph,
    required this.label,
    required this.onPressed,
    this.active = false,
  });
  final RaftGlyph glyph;
  final String label;
  final VoidCallback? onPressed;
  final bool active;

  @override
  Widget build(BuildContext context) => RaftButton(
    label: '',
    glyph: glyph,
    tooltip: label,
    semanticLabel: label,
    uiVariant: active ? RaftButtonVariant.outline : RaftButtonVariant.ghost,
    uiSize: RaftTokens.of(context).desktop
        ? RaftButtonSize.iconMd
        : RaftButtonSize.iconLg,
    onPressed: onPressed,
  );
}

class RaftLightboxHeader extends StatelessWidget {
  const RaftLightboxHeader({
    super.key,
    required this.title,
    required this.onClose,
    this.leading,
    this.meta,
    this.subtitle,
    this.actions = const [],
    this.titleBold = false,
    this.borderWidth = 1,
    this.closeLabel = 'Close Preview',
  });
  final String title, closeLabel;
  final String? subtitle;
  final Widget? leading, meta;
  final List<Widget> actions;
  final bool titleBold;
  final double borderWidth;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final surface = t.canvas;
    final rowHeight = t.desktop
        ? RaftDesktopMetrics.headerHeight
        : RaftLight.headerHeight;
    final grows = RaftScaled.grows(context);
    return RaftStatusBarSource(
      color: surface,
      child: DefaultTextHeightBehavior(
        textHeightBehavior: raftCssTextHeightBehavior,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: surface,
            border: Border(bottom: BorderSide(color: t.colors['line-seam']!)),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: rowHeight,
              maxHeight: grows ? double.infinity : rowHeight,
            ),
            child: Padding(
              // ds-allow: Web lightbox header 1px bottom rule offset
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 1),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        if (leading != null) ...[
                          leading!,
                          const SizedBox(width: 6),
                        ],
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: grows ? null : 1,
                                softWrap: grows,
                                overflow: grows
                                    ? TextOverflow.clip
                                    : TextOverflow.ellipsis,
                                style: t.scale(
                                  RaftTypeScale.headline,
                                  weight: FontWeight.w700,
                                ),
                              ),
                              if (subtitle != null)
                                Text(
                                  subtitle!,
                                  maxLines: grows ? null : 1,
                                  softWrap: grows,
                                  overflow: grows
                                      ? TextOverflow.clip
                                      : TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: t.bodyFont,
                                    fontSize: 12,
                                    height: 16 / 12,
                                    color: t.muted,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (meta != null) ...[const SizedBox(width: 12), meta!],
                  const SizedBox(width: 12),
                  for (final action in actions) ...[
                    action,
                    const SizedBox(width: 4),
                  ],
                  RaftLightboxIconAction(
                    glyph: RaftGlyph.x,
                    label: closeLabel,
                    onPressed: onClose,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RaftLightboxAside extends StatelessWidget {
  const RaftLightboxAside({
    super.key,
    required this.child,
    this.borderWidth = 2,
    this.topBorder = false,
  });
  final Widget child;
  final double borderWidth;
  final bool topBorder;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final color = t.colors['line-seam']!;
    return Container(
      width: raftLightboxAsideWidth,
      decoration: BoxDecoration(
        color: t.canvas,
        border: Border(
          left: BorderSide(color: color),
          top: topBorder ? BorderSide(color: color) : BorderSide.none,
        ),
      ),
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topLeft,
          minWidth: raftLightboxAsideWidth,
          maxWidth: raftLightboxAsideWidth,
          child: child,
        ),
      ),
    );
  }
}

class RaftAttachmentLightbox extends StatelessWidget {
  const RaftAttachmentLightbox({
    super.key,
    required this.title,
    required this.child,
    required this.onClose,
    this.actions = const [],
    this.footer,
    this.titleBold = false,
    this.closeLabel = 'Close Preview',
    this.onResetZoom,
    this.meta,
    this.subtitle,
    this.leading,
    this.aside,
    this.asideOpen = false,
    this.overlay,
    this.overlayInset = 0,
    this.page = false,
    this.shortcuts = const {},
  });
  final String title, closeLabel;
  final Widget child;
  final VoidCallback onClose;
  final List<Widget> actions;
  final Map<ShortcutActivator, VoidCallback> shortcuts;
  final Widget? footer;
  final bool titleBold;
  final Widget? meta;
  final String? subtitle;
  final Widget? leading;
  final Widget? aside;
  final bool asideOpen;
  final Widget? overlay;
  final double overlayInset;
  final bool page;
  final VoidCallback? onResetZoom;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final wide = MediaQuery.sizeOf(context).width >= raftLightboxSmBreakpoint;
    final stage = Stack(
      children: [
        Positioned.fill(
          child: RaftLightboxStageInset(
            vertical: overlay == null ? 0 : overlayInset,
            child: child,
          ),
        ),
        if (overlay != null) Positioned.fill(child: overlay!),
      ],
    );
    final Widget body;
    if (aside == null) {
      body = stage;
    } else if (wide) {
      body = Row(
        children: [
          Expanded(child: stage),
          AnimatedContainer(
            duration: raftMotionDuration(
              context,
              const Duration(milliseconds: 300),
            ),
            curve: Curves.easeInOut,
            width: asideOpen ? raftLightboxAsideWidth : 0,
            child: asideOpen
                ? RaftLightboxAside(child: aside!)
                : Offstage(child: RaftLightboxAside(child: aside!)),
          ),
        ],
      );
    } else {
      final seam = BorderSide(color: t.colors['line-seam']!);
      body = Stack(
        children: [
          Positioned.fill(child: stage),
          if (asideOpen)
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: t.canvas,
                  border: Border(left: seam, top: seam),
                ),
                child: aside!,
              ),
            ),
        ],
      );
    }
    final content = CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): onClose,
        SingleActivator(
          LogicalKeyboardKey.keyW,
          control: !usesCommandShortcuts(),
          meta: usesCommandShortcuts(),
        ): onClose,
        if (onResetZoom != null) ...{
          const SingleActivator(LogicalKeyboardKey.digit0): onResetZoom!,
          const SingleActivator(LogicalKeyboardKey.numpad0): onResetZoom!,
        },
        ...shortcuts,
      },
      child: Focus(
        autofocus: true,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              if (page)
                RaftPanelHeaderBar(
                  title: title,
                  onBack: onClose,
                  backTooltip: closeLabel,
                  actions: [if (meta != null) meta!, ...actions],
                )
              else
                RaftLightboxHeader(
                  title: title,
                  subtitle: subtitle,
                  leading: leading,
                  titleBold: titleBold,
                  meta: meta,
                  actions: actions,
                  borderWidth: 2,
                  closeLabel: closeLabel,
                  onClose: onClose,
                ),
              Expanded(
                child: footer == null
                    ? Padding(
                        padding: EdgeInsets.only(
                          bottom: raftBottomInset(context),
                        ),
                        child: body,
                      )
                    : body,
              ),
              if (footer != null)
                RaftBottomInsetSurface(
                  color: t.panel,
                  child: SizedBox(width: double.infinity, child: footer!),
                ),
            ],
          ),
        ),
      ),
    );
    return page
        ? Material(color: t.colors['layer-backdrop']!, child: content)
        : Dialog.fullscreen(
            backgroundColor: raftLightboxBackdropOf(t),
            child: content,
          );
  }
}

class RaftLightboxStageInset extends InheritedWidget {
  const RaftLightboxStageInset({
    super.key,
    required this.vertical,
    required super.child,
  });
  final double vertical;

  static double of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<RaftLightboxStageInset>()
          ?.vertical ??
      0;

  @override
  bool updateShouldNotify(RaftLightboxStageInset oldWidget) =>
      vertical != oldWidget.vertical;
}

class RaftLightboxStageTap extends StatelessWidget {
  const RaftLightboxStageTap({
    super.key,
    required this.imageKey,
    required this.onClose,
    required this.child,
  });
  final GlobalKey imageKey;
  final VoidCallback onClose;
  final Widget child;

  @override
  Widget build(BuildContext context) => GestureDetector(
    key: const ValueKey('lightbox-stage'),
    behavior: HitTestBehavior.translucent,
    onTapUp: (details) {
      final box = imageKey.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) return;
      final local = box.globalToLocal(details.globalPosition);
      if (!(Offset.zero & box.size).contains(local)) onClose();
    },
    child: child,
  );
}

class RaftLightboxCounter extends StatelessWidget {
  const RaftLightboxCounter({
    super.key,
    required this.index,
    required this.count,
  });
  final int index, count;

  @override
  Widget build(BuildContext context) => DefaultTextStyle.merge(
    style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
    child: RaftBadge(
      label: '${index + 1} / $count',
      appearance: RaftBadgeRecipeAppearance.outline,
    ),
  );
}

class RaftLightboxLoading extends StatelessWidget {
  const RaftLightboxLoading({super.key});

  @override
  Widget build(BuildContext context) => const Center(
    child: SizedBox.square(
      dimension: 256,
      child: Center(
        child: RaftSpinner(inverse: true, recipeSize: RaftSpinnerRecipeSize.lg),
      ),
    ),
  );
}

class RaftLightboxFailure extends StatelessWidget {
  const RaftLightboxFailure({
    super.key,
    required this.title,
    required this.message,
  });
  final String title, message;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final ink = t.ui['foreground-on-hud'].withValues(alpha: .7);
    return Center(
      child: SizedBox.square(
        dimension: 256,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            RaftIcon(RaftGlyph.imageOff, size: 36, color: ink),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: t.scale(RaftTypeScale.callout, color: ink),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              raftText(context, message),
              textAlign: TextAlign.center,
              style: t.scale(RaftTypeScale.caption, color: ink),
            ),
          ],
        ),
      ),
    );
  }
}
