import 'package:flutter/material.dart';

import '../previews.dart';

import 'package:raft_ui/raft_ui.dart';

@RaftPreviews('Channel header', size: Size(390, 160))
Widget channelHeaderPreview() => const _ChannelHeaderPreview();

class _ChannelHeaderPreview extends StatefulWidget {
  const _ChannelHeaderPreview();
  @override
  State<_ChannelHeaderPreview> createState() => _ChannelHeaderPreviewState();
}

class _ChannelHeaderPreviewState extends State<_ChannelHeaderPreview> {
  String result = 'Ready';
  @override
  Widget build(BuildContext context) => Column(
    children: [
      RaftChannelHeader(
        name: 'Public channel',
        description: 'A public description can wrap without hiding the channel identity.',
        onBack: () => setState(() => result = 'Back'),
        onSearch: () => setState(() => result = 'Search Channel'),
        onSettings: () => setState(() => result = 'Channel Settings'),
      ),
      Text(result),
    ],
  );
}

@RaftPreviews('Desktop panel header flow', size: Size(960, 180))
Widget desktopPanelHeaderPreview() => const _DesktopPanelHeaderPreview();

class _DesktopPanelHeaderPreview extends StatefulWidget {
  const _DesktopPanelHeaderPreview();
  @override
  State<_DesktopPanelHeaderPreview> createState() =>
      _DesktopPanelHeaderPreviewState();
}

class _DesktopPanelHeaderPreviewState
    extends State<_DesktopPanelHeaderPreview> {
  String result = 'Ready';
  bool expanded = false;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      RaftChannelHeader(
        name: 'design',
        description: 'Product and UI decisions',
        onSearch: () => setState(() => result = 'Search Channel'),
        onSettings: () => setState(() => result = 'Channel Settings'),
      ),
      RaftPanelHeaderBar(
        title: 'Designer',
        subtitle: '@designer',
        actions: [
          raftConversationHeaderToggle(
            glyph: expanded ? RaftGlyph.minimize2 : RaftGlyph.maximize2,
            label: expanded ? 'Restore' : 'Expand',
            pressed: expanded,
            onPressed: () => setState(() => expanded = !expanded),
          ),
          RaftPanelIconButton(
            glyph: RaftGlyph.x,
            tooltip: 'Close Profile',
            onPressed: () => setState(() => result = 'Close Profile'),
          ),
        ],
      ),
      Text(result),
    ],
  );
}

@RaftPreviews('DM header', size: Size(960, 160))
Widget dmHeaderPreview() => const _DmHeaderPreview();

class _DmHeaderPreview extends StatefulWidget {
  const _DmHeaderPreview();
  @override
  State<_DmHeaderPreview> createState() => _DmHeaderPreviewState();
}

class _DmHeaderPreviewState extends State<_DmHeaderPreview> {
  String result = 'Ready';
  @override
  Widget build(BuildContext context) => Column(
    children: [
      RaftDmHeader(
        name: 'Cindy',
        avatar: const RaftAvatar(
          name: 'Cindy',
          kind: RaftAvatarKind.agent,
          mountedContext: RaftMountedAvatarContext.panelHeader,
        ),
        activity: RaftActivityTone.working,
        activityText: 'Capturing visual testing baselines',
        onSearch: () => setState(() => result = 'Search DM'),
        onSettings: () => setState(() => result = 'DM Settings'),
      ),
      RaftDmHeader(
        name: 'Designer',
        avatar: const RaftAvatar(
          name: 'Designer',
          mountedContext: RaftMountedAvatarContext.panelHeader,
        ),
        muted: true,
        onBack: () => setState(() => result = 'Back'),
        onSearch: () => setState(() => result = 'Search DM'),
        onSettings: () => setState(() => result = 'DM Settings'),
      ),
      Text(result),
    ],
  );
}
