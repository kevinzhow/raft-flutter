import 'package:flutter/material.dart';

import '../previews.dart';

import 'package:raft_ui/raft_ui.dart';

@RaftPreviews(
  'Mounted directory rows: identity and selection',
  size: Size(390, 260),
)
Widget directoryNavigationPreview() {
  var selected = 'Cindy';
  return StatefulBuilder(
    builder: (context, update) => Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (name, agent, description) in [
            ('Cindy', true, 'Engineering operator'),
            ('Cody', true, 'Full stack developer'),
            ('Kevin', false, ''),
          ])
            RaftNavItem(
              label: name,
              conversationKind: RaftConversationNavKind.memberRoster,
              selected: selected == name,
              description: description.isEmpty ? null : description,
              wrap: description.isNotEmpty,
              leading: RaftAvatar(
                name: name,
                kind: agent ? RaftAvatarKind.agent : RaftAvatarKind.human,
                mountedContext: RaftMountedAvatarContext.sidebarList,
              ),
              onTap: () => update(() => selected = name),
            ),
        ],
      ),
    ),
  );
}

@RaftPreviews(
  'Mounted sidebar: computer groups and human descriptions',
  size: Size(390, 420),
)
Widget mountedSidebarPreview() {
  var expanded = true;
  var selected = 'Cindy';
  return StatefulBuilder(
    builder: (context, update) => RaftMountedSidebarFrame(
      header: const RaftChatSidebarHeading(label: 'Members'),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        children: [
          RaftSidebarMachineGroup(
            name: 'K8-Plus',
            count: 1,
            expanded: expanded,
            onExpandedChanged: (value) => update(() => expanded = value),
            children: [
              RaftNavItem(
                label: 'Cindy',
                description: 'Engineering operator',
                conversationKind: RaftConversationNavKind.directory,
                selected: selected == 'Cindy',
                leading: const RaftAvatar(
                  name: 'Cindy',
                  kind: RaftAvatarKind.agent,
                  mountedContext: RaftMountedAvatarContext.sidebarList,
                ),
                onTap: () => update(() => selected = 'Cindy'),
              ),
            ],
          ),
          RaftNavItem(
            label: 'Kevin',
            labelSuffix: '(you)',
            description: 'Product builder',
            conversationKind: RaftConversationNavKind.directory,
            selected: selected == 'Kevin',
            leading: const RaftAvatar(
              name: 'Kevin',
              kind: RaftAvatarKind.human,
              mountedContext: RaftMountedAvatarContext.sidebarList,
            ),
            onTap: () => update(() => selected = 'Kevin'),
          ),
        ],
      ),
    ),
  );
}

@RaftPreviews('Mounted sidebar: loading rows', size: Size(390, 240))
Widget mountedSidebarLoadingPreview() => const RaftMountedSidebarFrame(
  header: RaftChatSidebarHeading(label: 'Channels'),
  body: Align(
    alignment: Alignment.topCenter,
    child: RaftSidebarRowsSkeleton(icon: true),
  ),
);

@RaftPreviews(
  'Mounted channel unread, mute and draft states',
  size: Size(390, 240),
)
Widget sidebarUnreadIndicatorsPreview() => Padding(
  padding: const EdgeInsets.all(8),
  child: Column(
    children: [
      for (final (name, joined, muted, unread, draft) in [
        ('general', true, false, 4, false),
        ('muted channel', true, true, 104, false),
        ('unjoined channel', false, false, 8, false),
        ('draft channel', true, false, 0, true),
      ])
        RaftNavItem(
          label: name,
          glyph: RaftGlyph.hash,
          conversationKind: RaftConversationNavKind.channel,
          joined: joined,
          activityMuted: muted,
          unread: unread,
          hasDraft: draft,
          onTap: () {},
        ),
    ],
  ),
);
