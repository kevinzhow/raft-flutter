import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/raft_location.dart';
import '../data/workspace_controller.dart';
import '../data/thread_agent_followers.dart' show threadFollowerProfileKey;
import 'agent_detail_view.dart';
import 'external_identity.dart';
import 'desktop_detail_host.dart';
import 'fleet_views.dart';
import 'member_profile_view.dart';

final _profilePanelKeys = Expando<GlobalKey>('profile panel');

/// One panel element for every shell of this workspace.
///
/// Below 768 the profile is a page of the phone navigator; above it the same
/// profile is a column of the desktop workspace. Those shells are different
/// widget trees, and each used to mint its own key, so a resize disposed the
/// panel and the edit window it had pushed. The shared key lets the framework
/// move that panel into the new tree in the same frame.
GlobalKey profilePanelKeyFor(WorkspaceController controller) =>
    _profilePanelKeys[controller] ??= GlobalKey(debugLabel: 'profile-panel');

/// Web `ConnectedProfilePanel`: the profile slot of the URL (`profile=`) as a
/// side panel (desktop column / phone page) for an agent, a member or an
/// external message author. Closing returns to the surface underneath.
class ProfileSidePanel extends StatelessWidget {
  const ProfileSidePanel({
    super.key,
    required this.controller,
    required this.profile,
    required this.agentTab,
    required this.onClose,
    this.profileHost,
    this.onBack,
    this.onMessage,
    this.takeFocus = true,
  });
  final WorkspaceController controller;
  final WorkspaceController? profileHost;
  final RaftProfileLocation profile;

  /// `?agentTab=` deep link (the hover card's "Recent activity").
  final String? agentTab;
  final VoidCallback onClose;
  final bool takeFocus;

  /// Phone page stack: back leads the header (the panel is a full page).
  final VoidCallback? onBack;
  final Future<void> Function(RaftProfileKind kind, String id)? onMessage;

  @override
  Widget build(BuildContext context) {
    final w = controller;
    final profiles = profileHost ?? w;
    final key = ValueKey('profile-${profile.kind.name}-${profile.id}');
    final Widget body = switch (profile.kind) {
      RaftProfileKind.agent => FleetDetail(
        key: key,
        controller: w,
        computers: false,
        initial:
            w.services.entityDirectory.agent(profile.id) ??
            (w.agentTabCache.peek(threadFollowerProfileKey(profile.id))
                as Map<String, dynamic>?) ??
            {'id': profile.id},
        initialTab: agentDetailTabNamed(agentTab) ?? AgentDetailTab.profile,
        // Web AgentDetailPanel: the tab is the address's, written in place.
        onAgentTabChanged: profiles.replaceAgentTab,
        onClose: onBack ?? onClose,
        closeAction: true,
        // Closing the profile replaces its history entry (like the member
        // profile's Message); `onBack` would pop the DM opened after it.
        onLeaveForMessage: onClose,
        // Nested creator / created-agent navigation stays in this panel.
        onOpenAgent: (id) => profiles.openProfile(RaftProfileKind.agent, id),
        onOpenCreator: profileHost == null ? null : profiles.openProfile,
      ),
      RaftProfileKind.human => MemberProfileView(
        key: key,
        controller: w,
        userId: profile.id,
        channelId: profile.channelId,
        onClose: onClose,
        onBack: onBack,
        onOpenAgent: profileHost == null
            ? null
            : (id) => profiles.openProfile(RaftProfileKind.agent, id),
        onMessage: onMessage == null
            ? null
            : () => onMessage!(RaftProfileKind.human, profile.id),
      ),
      RaftProfileKind.computer => FleetDetail(
        key: key,
        controller: w,
        computers: true,
        initial:
            w.services.entityDirectory.computer(profile.id) ??
            {'id': profile.id},
        onClose: onBack ?? onClose,
        closeAction: true,
        onOpenAgent: (id) => profiles.openProfile(RaftProfileKind.agent, id),
        onOpenCreator: profileHost == null ? null : profiles.openProfile,
      ),
      RaftProfileKind.external => ExternalProfileSource(
        key: key,
        controller: profiles,
        messageId: profile.id,
        channelId: profile.channelId ?? '',
        isMention: profile.isMention,
        builder: (author) => ExternalIdentityDetailPanel(
          controller: w,
          profile: author,
          onClose: onClose,
          onBack: onBack,
          showCompactClose: profileHost != null,
        ),
        fallback: (failed) => SourceProfileLoadingPanel(
          onBack: onBack,
          onClose: onClose,
          error: failed ? 'Profile unavailable' : null,
        ),
      ),
    };
    final panel = KeyedSubtree(
      key: const Key('profile-panel'),
      child: RaftProfilePanelSurface(child: body),
    );
    return takeFocus &&
            onBack == null &&
            profile.kind == RaftProfileKind.computer
        ? DesktopDetailFocus(
            key: key,
            open: true,
            restoreOnUnmount: true,
            builder: (scope) => FocusScope(node: scope, child: panel),
          )
        : panel;
  }
}

/// Owner-approved difference (docs/parity.md): Web's docked profile panel is
/// non-modal and closes only from its X / Escape; on wide layouts a tap that
/// lands outside the panel also dismisses it. The tap is observed through a
/// raw pointer [Listener], so it never enters the gesture arena and the tapped
/// control still works. A tap that retargets the profile (another sender
/// avatar, a mention) switches it instead of closing it.
class ProfileOutsideTapDismiss extends StatefulWidget {
  const ProfileOutsideTapDismiss({
    super.key,
    required this.controller,
    required this.panelKey,
    required this.enabled,
    required this.onDismiss,
    required this.child,
  });
  final WorkspaceController controller;

  /// The mounted [ProfileSidePanel]; a tap inside its box is not outside.
  final GlobalKey panelKey;
  final bool enabled;
  final VoidCallback onDismiss;
  final Widget child;

  @override
  State<ProfileOutsideTapDismiss> createState() =>
      _ProfileOutsideTapDismissState();
}

class _ProfileOutsideTapDismissState extends State<ProfileOutsideTapDismiss> {
  int? pointer;
  Offset? down;
  String? target;

  bool insidePanel(Offset global) {
    final box = widget.panelKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached) return false;
    return (box.localToGlobal(Offset.zero) & box.size).contains(global);
  }

  void onDown(PointerDownEvent e) {
    final profile = widget.controller.location.profile;
    final panel = widget.panelKey.currentContext?.findRenderObject();
    if (!widget.enabled ||
        profile == null ||
        panel is! RenderBox ||
        !panel.attached ||
        e.kind == PointerDeviceKind.mouse && e.buttons != kPrimaryButton ||
        insidePanel(e.position)) {
      pointer = null;
      return;
    }
    pointer = e.pointer;
    down = e.position;
    target = widget.controller.location.uri.toString();
  }

  void onUp(PointerUpEvent e) {
    if (e.pointer != pointer) return;
    pointer = null;
    final start = down, was = target;
    if (start == null || was == null) return;
    // A scroll / drag is not a tap.
    if ((e.position - start).distance > kTouchSlop) return;
    // The tapped control's own handler runs when the arena sweeps right after
    // this event; decide afterwards whether the profile was retargeted.
    // ignore: raft_lints/avoid_unreviewed_idle_work -- One-shot deferral out of a build or notification; the callback does not schedule another microtask itself.
    scheduleMicrotask(() {
      if (!mounted || !widget.enabled) return;
      // Any location change (another profile, a thread or task opened /
      // closed, a message jump) is the tapped control's own effect: keep it.
      if (widget.controller.location.uri.toString() == was) {
        widget.onDismiss();
      }
    });
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: onDown,
    onPointerUp: onUp,
    onPointerCancel: (e) {
      if (e.pointer == pointer) pointer = null;
    },
    child: widget.child,
  );
}
