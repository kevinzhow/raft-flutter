import 'package:flutter/material.dart';

import 'adaptive_workspace.dart' show RaftRailDestination, RaftWorkspaceRail;
import 'banner.dart';
import 'channel_header.dart' show raftCollapseWhitespace;
import 'components.dart' show RaftConversationNavKind, RaftNavItem;
import 'design_primitives.dart';
import 'icons.dart';
import 'localization.dart';
import 'mobile_navigation.dart' show RaftMobileRootHeader;
import 'page_tokens.dart';
import 'panel_layout.dart' show RaftCssText, RaftPanelHeaderBar;
import 'recipe_surface.dart';
import 'recipes/banner.g.dart';
import 'recipes/button_variants.g.dart'
    show RaftButtonRecipeSize, RaftButtonRecipeVariant;
import 'settings_controls.dart';
import 'settings_layout.dart';
import 'sidebar_frame.dart' show RaftMountedSidebarFrame;
import 'status_bar.dart';
import 'system_inset.dart';
import 'theme.dart';
import 'thread_composition.dart';
import 'viewport_breakpoints.dart';
import 'workspace_shell.dart'
    show
        RaftChatSidebarHeading,
        RaftWorkspaceRailAction,
        RaftWorkspaceRailFooter;

class RaftPublicServerLoading extends StatelessWidget {
  const RaftPublicServerLoading({super.key, this.label = 'Loading server…'});
  final String label;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: RaftTokens.of(context).colors['layer-canvas-muted']!,
    child: Center(
      child: Semantics(
        label: raftText(context, label),
        liveRegion: true,
        child: const RaftSpinner(size: 24),
      ),
    ),
  );
}

@immutable
class RaftPublicServerChannel {
  const RaftPublicServerChannel({required this.id, required this.name});
  final String id, name;
}

Widget _publicSidebarFrame(
  BuildContext context, {
  required Key frameKey,
  required String title,
  required double width,
  required Widget child,
  EdgeInsets padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
}) {
  final mobile =
      raftBreakpointWidth(context) < RaftLayoutMetrics.desktopBreakpoint;
  return SizedBox(
    key: frameKey,
    width: width,
    child: RaftMountedSidebarFrame(
      trailingEdge: !mobile || width.isFinite,
      header: mobile
          ? RaftMobileRootHeader(title: title)
          : RaftChatSidebarHeading(label: title),
      body: SingleChildScrollView(padding: padding, child: child),
    ),
  );
}

class RaftPublicChannelSidebar extends StatelessWidget {
  const RaftPublicChannelSidebar({
    super.key,
    required this.serverName,
    required this.channels,
    required this.selectedId,
    required this.onSelect,
    this.width,
    this.label = 'Public channels',
    this.fill = false,
  });
  final String serverName, label;
  final List<RaftPublicServerChannel> channels;
  final String? selectedId;
  final ValueChanged<String> onSelect;
  final bool fill;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final sm = raftBreakpointWidth(context) >= 640;
    return Semantics(
      container: true,
      label: raftText(context, label),
      child: _publicSidebarFrame(
        context,
        frameKey: const ValueKey('public-server-channel-sidebar'),
        title: serverName,
        width: fill ? double.infinity : (sm ? (width ?? 240) : 144),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 24),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    raftText(context, label),
                    maxLines: sm ? 1 : null,
                    overflow: sm ? TextOverflow.ellipsis : TextOverflow.clip,
                    style: t.sectionEyebrow(),
                  ),
                ),
              ),
            ),
            for (final channel in channels)
              RaftNavItem(
                key: ValueKey('public-channel-${channel.id}'),
                label: channel.name,
                glyph: RaftGlyph.hash,
                conversationKind: RaftConversationNavKind.channel,
                selected: channel.id == selectedId,
                onTap: () => onSelect(channel.id),
              ),
          ],
        ),
      ),
    );
  }
}

class RaftPublicBottomBanner extends StatelessWidget {
  const RaftPublicBottomBanner({
    super.key,
    required this.message,
    required this.actions,
  });
  final String message;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context), tokens = t.recipeTokens;
    final recipe = RaftBannerRecipe.resolve(
      status: RaftBannerRecipeStatus.info,
      size: RaftBannerRecipeSize.sm,
      states: t.recipeStates(
        extra: const {
          'group/banner:data-size=sm',
          'group/banner:data-status=info',
          'has:>data-slot=banner-action',
        },
      ),
      tokens: tokens,
    );
    final base = recipe.root.text(
      tokens,
      base: DefaultTextStyle.of(context).style,
    );
    final narrow = raftBreakpointWidth(context) < 640;
    final copy = Text(
      raftText(context, message),
      style: recipe.description
          .text(tokens, base: base)
          .copyWith(
            fontSize: narrow ? 12 : 14,
            fontWeight: FontWeight.w700,
            color: t.colors['foreground-banner-body'],
          ),
    );
    final buttons = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: RaftSpace.x2,
      children: actions,
    );
    return Semantics(
      key: const ValueKey('public-server-bottom-action'),
      container: true,
      liveRegion: true,
      child: RaftRecipeBox(
        style: recipe.root,
        tokens: tokens,
        width: double.infinity,
        applyText: false,
        padding: EdgeInsets.zero,
        decorationOverride: (d) => d.copyWith(
          borderRadius: BorderRadius.zero,
          border: d.border is Border
              ? Border(top: (d.border as Border).top)
              : d.border,
          boxShadow: const [],
        ),
        child: RaftBottomInsetSurface(
          avoidKeyboard: true,
          avoidSides: true,
          padding: EdgeInsets.symmetric(
            horizontal: narrow ? RaftSpace.x3 : RaftSpace.x5,
            vertical: narrow ? RaftSpace.x2 : recipe.root.padding.top,
          ),
          child: !narrow
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    copy,
                    const SizedBox(height: RaftSpace.x2),
                    Align(alignment: Alignment.centerLeft, child: buttons),
                  ],
                )
              : LayoutBuilder(
                  builder: (context, box) => Row(
                    children: [
                      Expanded(child: copy),
                      const SizedBox(width: RaftSpace.x2),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: box.maxWidth.isFinite
                              ? (box.maxWidth - RaftSpace.x2 - 120).clamp(
                                  0,
                                  1e9,
                                )
                              : double.infinity,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: buttons,
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

class RaftPublicActionButton extends StatelessWidget {
  const RaftPublicActionButton({
    super.key,
    required this.label,
    required this.glyph,
    required this.accent,
    required this.onPressed,
  });
  final String label;
  final RaftGlyph glyph;
  final bool accent;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => RaftSettingsRecipeButton(
    label: label,
    glyph: glyph,
    glyphSize: 16,
    variant: accent
        ? RaftButtonRecipeVariant.accent
        : RaftButtonRecipeVariant.outline,
    size: RaftButtonRecipeSize.sm,
    onPressed: onPressed,
  );
}

class RaftPublicFloatingBanner extends StatelessWidget {
  const RaftPublicFloatingBanner({
    super.key,
    required this.message,
    required this.top,
    this.action,
    this.warning = false,
  });
  final String message;
  final bool top, warning;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.paddingOf(context);
    return Positioned(
      left: safe.left,
      right: safe.right,
      top: top ? RaftSpace.x4 + safe.top : null,
      bottom: top ? null : RaftSpace.x4 + raftOverlayBottomInset(context),
      child: Align(
        alignment: Alignment.center,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 512),
          child: RaftBanner(
            status: warning
                ? RaftBannerRecipeStatus.warning
                : RaftBannerRecipeStatus.info,
            size: RaftBannerRecipeSize.sm,
            description: message,
            descriptionWeight: warning ? FontWeight.w700 : null,
            action: action,
          ),
        ),
      ),
    );
  }
}

class RaftPublicEmptyMessage extends StatelessWidget {
  const RaftPublicEmptyMessage(
    this.message, {
    super.key,
    this.hint = true,
    this.glyph,
    this.icon,
  });
  final String message;
  final Widget? icon;
  final bool hint;
  final RaftGlyph? glyph;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final hasGraphic = glyph != null || icon != null;
    final color = hasGraphic
        ? t.muted
        : hint
        ? (t.colors['foreground-hint'] ?? t.muted)
        : t.muted;
    final text = RaftCssText(
      raftText(context, message),
      textAlign: TextAlign.center,
      style: RaftTypography.inherited(
        t,
        size: 14,
        line: 20,
        weight: hasGraphic ? FontWeight.w500 : FontWeight.w400,
        color: color,
      ),
    );
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(RaftSpace.x6),
        child: glyph == null
            ? text
            : Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  RaftIcon(glyph!, size: 36, color: color),
                  text,
                ],
              ),
      ),
    );
  }
}

class RaftPublicAutoLoadOlder extends StatefulWidget {
  const RaftPublicAutoLoadOlder({
    super.key,
    required this.enabled,
    required this.onLoadOlder,
    required this.controller,
    required this.child,
    this.reverse = false,
  });
  final bool enabled, reverse;
  final VoidCallback onLoadOlder;
  final ScrollController controller;
  final Widget child;
  static const double margin = 120;

  @override
  State<RaftPublicAutoLoadOlder> createState() =>
      _RaftPublicAutoLoadOlderState();
}

class _RaftPublicAutoLoadOlderState extends State<RaftPublicAutoLoadOlder> {
  bool _atStart(ScrollMetrics m) =>
      (widget.reverse ? m.extentAfter : m.extentBefore) <=
      RaftPublicAutoLoadOlder.margin;

  void _ask() {
    if (mounted && widget.enabled) widget.onLoadOlder();
  }

  void _recheck() {
    if (!widget.enabled) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !widget.enabled || !widget.controller.hasClients) return;
      if (_atStart(widget.controller.position)) _ask();
    });
  }

  @override
  void initState() {
    super.initState();
    _recheck();
  }

  @override
  void didUpdateWidget(RaftPublicAutoLoadOlder old) {
    super.didUpdateWidget(old);
    _recheck();
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.depth == 0 && _atStart(n.metrics)) _ask();
          return false;
        },
        child: widget.child,
      );
}

class RaftPublicLoadingSpinner extends StatelessWidget {
  const RaftPublicLoadingSpinner({super.key, required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: Padding(
      padding: const EdgeInsets.all(RaftSpace.x6),
      child: Semantics(
        label: raftText(context, label),
        liveRegion: true,
        child: const RaftSpinner(size: 20),
      ),
    ),
  );
}

BorderSide _publicRule(RaftTokens t) =>
    BorderSide(color: t.colors['line-hairline'] ?? t.colors['line-muted']!);

class RaftPublicConversationSurface extends StatelessWidget {
  const RaftPublicConversationSurface({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: RaftTokens.of(context).colors['layer-conversation-content']!,
    child: child,
  );
}

class RaftPublicSurface extends StatelessWidget {
  const RaftPublicSurface({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final canvas = RaftTokens.of(context).colors['layer-canvas']!;
    return Material.maybeOf(context) != null
        ? ColoredBox(color: canvas, child: child)
        : Material(color: canvas, child: child);
  }
}

class RaftPublicSettingsSidebar extends StatelessWidget {
  const RaftPublicSettingsSidebar({
    super.key,
    required this.title,
    required this.child,
    this.width,
  });
  final String title;
  final Widget child;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final sm = raftBreakpointWidth(context) >= 640;
    return _publicSidebarFrame(
      context,
      frameKey: const ValueKey('public-server-settings-sidebar'),
      title: title,
      width: sm ? (width ?? 240) : 144,
      padding: const EdgeInsets.all(RaftSpace.x2),
      child: child,
    );
  }
}

class RaftPublicThreadColumn extends StatelessWidget {
  const RaftPublicThreadColumn({super.key, required this.child, this.width});
  final Widget child;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Container(
      width: width ?? 380,
      decoration: BoxDecoration(
        color: t.colors['layer-canvas'],
        border: Border(left: _publicRule(t)),
      ),
      child: child,
    );
  }
}

class RaftPublicThreadPanel extends StatelessWidget {
  const RaftPublicThreadPanel({
    super.key,
    required this.title,
    required this.channelContext,
    required this.closeLabel,
    required this.onClose,
    required this.showClose,
    required this.parent,
    required this.replies,
    required this.loading,
    required this.emptyTitle,
    required this.scrollController,
    this.error,
    this.onLoadOlder,
  });
  final String title, channelContext, closeLabel, emptyTitle;
  final VoidCallback onClose;
  final bool showClose, loading;
  final ScrollController scrollController;
  final Widget parent;
  final List<Widget> replies;
  final String? error;
  final VoidCallback? onLoadOlder;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final text = RaftSettingsText(t);
    final narrow = raftBreakpointWidth(context) < 1024;
    final parentBox = Container(
      key: const ValueKey('thread-panel-parent'),
      padding: const EdgeInsets.all(RaftSpace.x3),
      decoration: BoxDecoration(
        color: t.panel,
        border: Border(bottom: BorderSide(color: text.edge)),
      ),
      child: parent,
    );
    final Widget body;
    if (error != null) {
      body = ListView(
        children: [
          parentBox,
          Padding(
            padding: const EdgeInsets.all(RaftSpace.x3),
            child: RaftBanner(
              status: RaftBannerRecipeStatus.warning,
              description: error!,
            ),
          ),
        ],
      );
    } else if (replies.isEmpty && !loading) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          parentBox,
          Expanded(
            child: RaftPublicEmptyMessage(
              emptyTitle,
              hint: false,
              icon: RaftThreadIcon(size: 36, color: t.muted),
            ),
          ),
        ],
      );
    } else {
      body = RaftPublicAutoLoadOlder(
        enabled: onLoadOlder != null && !loading,
        onLoadOlder: () => onLoadOlder?.call(),
        controller: scrollController,
        child: ListView(
          controller: scrollController,
          children: [
            parentBox,
            for (final reply in replies)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: RaftSpace.x3),
                child: RaftPublicMessageRow(child: reply),
              ),
          ],
        ),
      );
    }
    return Container(
      key: const ValueKey('public-server-thread-panel'),
      color: t.colors['layer-canvas'],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RaftThreadHeader(
            presentation: RaftThreadPresentation.side,
            threadLabel: raftText(context, title),
            jumpLabel: '',
            backLabel: raftText(context, 'Back'),
            closeLabel: raftText(context, closeLabel),
            parentLabel: channelContext.replaceFirst('— ', ''),
            replyCount: replies.length,
            stackMeta: true,
            interactiveTitle: false,
            showBackOverride: narrow && !showClose,
            showCloseOverride: showClose,
            onBack: onClose,
            onClose: onClose,
            backKey: const ValueKey('thread-mobile-back'),
            closeKey: const ValueKey('thread-close'),
          ),
          Expanded(child: body),
        ],
      ),
    );
  }
}

class RaftPublicServerLayout extends StatelessWidget {
  const RaftPublicServerLayout({
    super.key,
    required this.columns,
    this.banner,
    this.rail,
    this.threadOverlay,
    this.overlays = const [],
  });
  final Widget columns;
  final Widget? banner, rail, threadOverlay;
  final List<Widget> overlays;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Material(
      type: MaterialType.transparency,
      child: RaftStatusBarHost(
        fallback: t.colors['layer-canvas']!,
        expand: true,
        child: Stack(
          children: [
            Positioned.fill(
              child: RaftPublicSurface(
                child: SafeArea(
                  left: false,
                  right: false,
                  bottom: false,
                  child: Row(
                    key: const ValueKey('public-server-page'),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ?rail,
                      Expanded(
                        child: Builder(
                          builder: (context) => MediaQuery.removePadding(
                            context: context,
                            removeLeft:
                                rail != null &&
                                Directionality.of(context) == TextDirection.ltr,
                            removeRight:
                                rail != null &&
                                Directionality.of(context) == TextDirection.rtl,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: Stack(
                                    children: [
                                      Positioned.fill(child: columns),
                                      if (threadOverlay != null)
                                        Positioned.fill(child: threadOverlay!),
                                    ],
                                  ),
                                ),
                                ?banner,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            ...overlays,
          ],
        ),
      ),
    );
  }
}

class RaftPublicChannelHeader extends StatelessWidget {
  const RaftPublicChannelHeader({
    super.key,
    required this.name,
    this.description = '',
    this.onBack,
    this.backLabel = 'Back to channels',
  });
  final String name, description;
  final VoidCallback? onBack;
  final String backLabel;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final meta = raftCollapseWhitespace(description);
    final ink = t.colors['sticker-ink']!;
    final fill = t.colors['layer-canvas-muted']!;
    final bar = RaftPanelHeaderBar(
      title: name,
      subtitle: meta.isEmpty ? null : meta,
      onBack: onBack,
      backKey: onBack == null
          ? null
          : const ValueKey('public-server-phone-back'),
      backTooltip: raftText(context, backLabel),
      iconSlot: Container(
        width: 27,
        height: 27,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: t.colors['brand-400'],
          borderRadius: BorderRadius.circular(
            t.size('radius.sticker', fallback: 4),
          ),
          border: Border.all(color: ink, width: 1.5),
          boxShadow: [
            BoxShadow(color: t.colors['sticker-edge']!, spreadRadius: 1.5),
          ],
        ),
        child: RaftIcon(RaftGlyph.hash, size: 14, color: ink, strokeWidth: 2),
      ),
    );
    return RaftStatusBarSource(
      color: fill,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: fill,
          border: Border(bottom: BorderSide(color: t.colors['line-muted']!)),
        ),
        child: bar,
      ),
    );
  }
}

class RaftPublicMessageRow extends StatelessWidget {
  const RaftPublicMessageRow({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

class RaftPublicRail extends StatelessWidget {
  const RaftPublicRail({
    super.key,
    required this.header,
    required this.chatLabel,
    required this.settingsLabel,
    required this.chatSelected,
    required this.settingsSelected,
    required this.onChat,
    required this.onSettings,
    this.help,
  });
  final Widget header;
  final String chatLabel, settingsLabel;
  final bool chatSelected, settingsSelected;
  final VoidCallback onChat, onSettings;
  final Widget? help;

  @override
  Widget build(BuildContext context) => RaftWorkspaceRail(
    key: const ValueKey('public-server-rail'),
    destinations: [
      RaftRailDestination(
        id: 'chat',
        label: chatLabel,
        glyph: RaftGlyph.messageSquare,
      ),
    ],
    selected: chatSelected ? 'chat' : '',
    onSelected: (_) => onChat(),
    workspaceName: '',
    workspaceTooltip: '',
    onWorkspace: () {},
    workspaceHeader: header,
    footer: RaftWorkspaceRailFooter(
      children: [
        ?help,
        RaftWorkspaceRailAction(
          key: const ValueKey('public-rail-settings'),
          label: settingsLabel,
          glyph: RaftGlyph.settings,
          selected: settingsSelected,
          onPressed: onSettings,
        ),
      ],
    ),
  );
}
