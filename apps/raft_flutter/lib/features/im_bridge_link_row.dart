// Web v1.71.2 one linked channel's row on Settings › IM bridges
// (features/settings/im-bridges/ImBridgeLinkRow.tsx): the Raft channel and
// its IM side, then the link's badge with its next step and why; owners and
// admins also get the row's menu (Open channel, Pause/Resume where one link
// pauses, Change, Disconnect). A member reads the row only, with
// "· An owner or admin can fix it" after a reason they can't act on.

import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/im_bridge_copy.dart';
import '../data/im_bridge_link_display.dart';
import '../data/im_bridges.dart';

/// What a row's buttons and menu ask the page to do with that link
/// (`ImBridgeLinkRowIntent` in Web): a link's next-step action, Pause, or
/// opening the Raft channel.
enum ImBridgeLinkRowIntent {
  enable,
  retry,
  openConnection,
  change,
  disconnect,
  resume,
  pause,
  openChannel,
}

ImBridgeLinkRowIntent _intentFor(ImBridgeLinkAction action) => switch (action) {
  ImBridgeLinkAction.enable => ImBridgeLinkRowIntent.enable,
  ImBridgeLinkAction.retry => ImBridgeLinkRowIntent.retry,
  ImBridgeLinkAction.openConnection => ImBridgeLinkRowIntent.openConnection,
  ImBridgeLinkAction.change => ImBridgeLinkRowIntent.change,
  ImBridgeLinkAction.disconnect => ImBridgeLinkRowIntent.disconnect,
  ImBridgeLinkAction.resume => ImBridgeLinkRowIntent.resume,
};

class ImBridgeLinkRow extends StatefulWidget {
  const ImBridgeLinkRow({
    super.key,
    required this.link,
    required this.channelLabel,
    required this.pausable,
    required this.canManage,
    required this.busy,
    required this.canChange,
    required this.onIntent,
    this.topRule = false,
  });

  final ImBridgeLink link;

  /// "#design"; null when this workspace doesn't know the channel.
  final String? channelLabel;

  /// The provider pauses one link (`capabilities.pausable`): Pause and
  /// Resume show only then.
  final bool pausable;

  /// An owner or admin (the provider's `canManage`): buttons and the menu; a
  /// member reads the row only.
  final bool canManage;
  final bool busy;

  /// "Change" opens the channel's IM bridge dialog where the page has it.
  final bool canChange;
  final void Function(ImBridgeLinkRowIntent intent, ImBridgeLink link) onIntent;

  /// The hairline above this row inside its group (the group sets it on
  /// direct [RaftListRow] children; this row's hover wrapper is not one).
  final bool topRule;

  @override
  State<ImBridgeLinkRow> createState() => _ImBridgeLinkRowState();
}

class _ImBridgeLinkRowState extends State<ImBridgeLinkRow> {
  bool _hovered = false, _focused = false;
  final RaftMenuController _menu = RaftMenuController();

  @override
  void initState() {
    super.initState();
    _menu.addListener(_menuChanged);
  }

  @override
  void dispose() {
    _menu.removeListener(_menuChanged);
    _menu.dispose();
    super.dispose();
  }

  void _menuChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final link = widget.link;
    final display = imBridgeLinkDisplay(link, pausable: widget.pausable);
    final values = imBridgeReasonValues(
      context,
      link.provider,
      link.remoteName,
    );
    final action =
        display.action == ImBridgeLinkAction.change && !widget.canChange
        ? null
        : display.action;
    final reason = display.reason == null
        ? null
        : raftFormat(context, display.reason!, values);
    final memberSuffix = !widget.canManage && display.needsManager
        ? raftText(context, 'An owner or admin can fix it')
        : null;
    final reasonLine = imBridgeReasonLine(reason, memberSuffix);
    final badge = display.badge;
    // With a mouse the ⋯ shows only while the row is hovered, holds focus or
    // its menu is open; by touch it always shows (`MENU_REVEAL`).
    final showMenu =
        RaftInteraction.of(context).touch ||
        _hovered ||
        _focused ||
        _menu.isOpen;
    final moreLabel = raftText(context, 'More');
    final showPause =
        widget.pausable &&
        (link.status == 'syncing' || link.status == 'paused');

    final row = RaftListRow(
      variant: RaftListRowVariant.plain,
      interactive: false,
      topRule: widget.topRule,
      semanticLabel: [
        widget.channelLabel ?? raftText(context, "A channel you can't see"),
        imBridgeRemoteLabel(context, link.provider, link.remoteName),
      ].join(', '),
      children: [
        Expanded(
          child: RaftListRowBody(
            children: [
              RaftListRowTitle(
                widget.channelLabel ??
                    raftText(context, "A channel you can't see"),
                localize: false,
              ),
              RaftListRowSubtitle(
                imBridgeRemoteLabel(context, link.provider, link.remoteName),
                localize: false,
              ),
              if (badge != null) ...[
                Padding(
                  padding: const EdgeInsets.only(top: RaftSpace.x1),
                  child: Wrap(
                    spacing: RaftSpace.x2,
                    runSpacing: RaftSpace.x1,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      RaftBadge(
                        key: const ValueKey('im-bridge-link-badge'),
                        label: raftText(context, badge.label),
                        variant: badge.variant == 'muted'
                            ? RaftBadgeRecipeVariant.muted
                            : RaftBadgeRecipeVariant.warning,
                      ),
                      if (widget.canManage && action != null)
                        RaftButton(
                          key: ValueKey('im-bridge-link-action-${action.name}'),
                          label: raftFormat(
                            context,
                            imBridgeLinkActionLabels[action] ?? action.name,
                            values,
                          ),
                          uiVariant: RaftButtonVariant.outline,
                          uiSize: RaftButtonSize.compact,
                          onPressed: widget.busy
                              ? null
                              : () => widget.onIntent(_intentFor(action), link),
                        ),
                    ],
                  ),
                ),
                if (reasonLine != null)
                  Padding(
                    padding: const EdgeInsets.only(top: RaftSpace.x1),
                    child: Text(
                      reasonLine,
                      key: const ValueKey('im-bridge-link-reason'),
                      style: t.scale(RaftTypeScale.footnote, color: t.muted),
                    ),
                  ),
              ],
            ],
          ),
        ),
        if (widget.canManage)
          IgnorePointer(
            ignoring: !showMenu && !widget.busy,
            child: Opacity(
              opacity: showMenu ? 1 : 0,
              alwaysIncludeSemantics: true,
              child: RaftDropdownMenu(
                controller: _menu,
                label: moreLabel,
                tooltip: moreLabel,
                kind: RaftMenuKind.dropdownMenu,
                side: RaftDropdownSide.bottom,
                align: RaftDropdownAlign.end,
                sideOffset: 4,
                enabled: !widget.busy,
                entries: [
                  RaftMenuEntry(
                    label: raftText(context, 'Open channel'),
                    onPressed: () => widget.onIntent(
                      ImBridgeLinkRowIntent.openChannel,
                      link,
                    ),
                  ),
                  if (showPause)
                    RaftMenuEntry(
                      label: raftText(
                        context,
                        link.status == 'paused' ? 'Resume' : 'Pause',
                      ),
                      onPressed: () => widget.onIntent(
                        link.status == 'paused'
                            ? ImBridgeLinkRowIntent.resume
                            : ImBridgeLinkRowIntent.pause,
                        link,
                      ),
                    ),
                  if (widget.canChange)
                    RaftMenuEntry(
                      label: raftText(context, 'Change'),
                      onPressed: () =>
                          widget.onIntent(ImBridgeLinkRowIntent.change, link),
                    ),
                  RaftMenuEntry(
                    label: raftText(context, 'Disconnect'),
                    onPressed: () =>
                        widget.onIntent(ImBridgeLinkRowIntent.disconnect, link),
                  ),
                ],
                triggerBuilder: (context, focus, onPressed) => RaftButton(
                  key: const ValueKey('im-bridge-link-menu'),
                  focusNode: focus,
                  uiVariant: RaftButtonVariant.ghost,
                  uiSize: RaftButtonSize.iconMd,
                  glyph: RaftGlyph.ellipsis,
                  tooltip: moreLabel,
                  semanticLabel: moreLabel,
                  onPressed: widget.busy ? null : onPressed,
                ),
              ),
            ),
          ),
      ],
    );

    return RaftHoverRegion(
      onEnter: (event) {
        if (event.kind == PointerDeviceKind.mouse ||
            event.kind == PointerDeviceKind.stylus) {
          setState(() => _hovered = true);
        }
      },
      onExit: (_) => setState(() => _hovered = false),
      child: Focus(
        canRequestFocus: false,
        onFocusChange: (focused) => setState(() => _focused = focused),
        child: row,
      ),
    );
  }
}
