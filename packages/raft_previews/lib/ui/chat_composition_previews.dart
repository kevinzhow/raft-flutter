import 'package:flutter/material.dart';

import '../previews.dart';

import 'package:raft_ui/raft_ui.dart';

@RaftPreviews('Mounted chat sidebar groups', size: Size(320, 560))
Widget mountedChatSidebarGroupsPreview() => const _GroupPreview();

@RaftPreviews('Add conversations to a section', size: Size(480, 440))
Widget sidebarAddConversationsPreview() => RaftSidebarAddConversationsDialog(
  name: 'Delivery',
  candidates: const {'planning': 'Planning', 'review': 'Review'},
  initial: const {'planning'},
  onClose: () {},
  onSubmit: (_) {},
);

@RaftPreviews('External sidebar row', size: Size(320, 84))
Widget sidebarExternalRowPreview() => RaftNavItem(
  label: 'Partner sync',
  leading: const RaftExternalChannelMark(size: 16),
  conversationKind: RaftConversationNavKind.channel,
  onTap: () {},
);

@RaftPreviews('Conversation tabs desktop', size: Size(1024, 220))
Widget conversationTabsDesktopPreview() =>
    const _TabPreview(RaftDensity.desktop);

@RaftPreviews('Conversation tabs phone touch', size: Size(390, 220))
Widget conversationTabsTouchPreview() => const _TabPreview(RaftDensity.touch);

@RaftPreviews('Composer task action', size: Size(640, 440))
Widget composerTaskActionPreview() => const _TaskPreview();

@RaftPreviews('Recipe group opacity', size: Size(390, 180))
Widget recipeGroupOpacityPreview() => Padding(
  padding: const EdgeInsets.all(24),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const RaftButton(
        label: 'Create Cindy',
        tone: RaftButtonRecipeVariant.accent,
        size: RaftButtonRecipeSize.lg,
        expand: true,
        opacityCompositing: RaftOpacityCompositing.alphaFilter,
      ),
      const SizedBox(height: 16),
      RaftCssOpacity(
        opacity: .4,
        child: RaftButton(
          label: 'Create Cindy',
          tone: RaftButtonRecipeVariant.accent,
          size: RaftButtonRecipeSize.lg,
          expand: true,
          onPressed: () {},
        ),
      ),
    ],
  ),
);

@RaftPreviews('Composer editable CSS line boxes', size: Size(390, 240))
Widget composerEditableLineBoxPreview() => SingleChildScrollView(
  // Anchored at the bottom like a composer; scrolls when larger text makes it
  // taller than the preview.
  reverse: true,
  child: RaftComposer(
    initialDraft: 'Review the Android composer crop before release.',
    suggestions: const [
      RaftComposerSuggestion(
        type: 'external',
        id: 'synthetic-slack',
        name: 'ada-slack',
        title: 'Ada Slack',
      ),
    ],
    onImagePick: () {},
    onAttach: () {},
    onSend: (_) async => false,
  ),
);

class _GroupPreview extends StatefulWidget {
  const _GroupPreview();
  @override
  State<_GroupPreview> createState() => _GroupPreviewState();
}

class _GroupPreviewState extends State<_GroupPreview> {
  final expanded = {
    for (final kind in RaftChatSidebarGroupKind.values) kind: true,
  };
  var hideEmpty = false, loading = false, actions = 0;
  @override
  Widget build(BuildContext context) => RaftDensityScope(
    density: RaftDensity.desktop,
    child: ListView(
      children: [
        for (final kind in RaftChatSidebarGroupKind.values)
          RaftChatSidebarGroup(
            kind: kind,
            label: switch (kind) {
              RaftChatSidebarGroupKind.pinned => 'Pinned',
              RaftChatSidebarGroupKind.joint => 'Joint channels',
              RaftChatSidebarGroupKind.channels => 'Channels',
              RaftChatSidebarGroupKind.directMessages => 'Direct messages',
            },
            count: 0,
            // ignore: raft_lints/avoid_render_index_assertion -- Preview-only widget; the map is built over every kind.
            expanded: expanded[kind]!,
            hideEmpty: hideEmpty,
            loading: loading,
            emptyLabel: switch (kind) {
              RaftChatSidebarGroupKind.pinned =>
                'Drag channels or DMs here to pin',
              RaftChatSidebarGroupKind.joint => 'No joint channels yet',
              RaftChatSidebarGroupKind.channels => 'No channels yet',
              RaftChatSidebarGroupKind.directMessages => '',
            },
            onExpandedChanged: (value) =>
                setState(() => expanded[kind] = value),
            actions: [
              RaftSidebarSectionAction(
                label: 'Sort ${kind.name}',
                glyph: RaftGlyph.arrowDownUp,
                onPressed: () => setState(() => actions++),
              ),
              if (kind == RaftChatSidebarGroupKind.channels ||
                  kind == RaftChatSidebarGroupKind.joint)
                RaftSidebarSectionAction(
                  label: 'Add ${kind.name}',
                  glyph: RaftGlyph.plus,
                  onPressed: () => setState(() => actions++),
                ),
            ],
            children: const [],
          ),
        const RaftSeparator(),
        // Fixture controls are outside the source section composition.
        Wrap(
          spacing: 8,
          children: [
            RaftTextButton(
              label: hideEmpty ? 'Show Empty Groups' : 'Hide Empty Groups',
              onPressed: () => setState(() => hideEmpty = !hideEmpty),
            ),
            RaftTextButton(
              label: loading ? 'Finish Loading' : 'Begin Loading',
              onPressed: () => setState(() => loading = !loading),
            ),
          ],
        ),
        Text('Fixture action receipts: $actions'),
      ],
    ),
  );
}

class _TabPreview extends StatefulWidget {
  const _TabPreview(this.density);
  final RaftDensity density;
  @override
  State<_TabPreview> createState() => _TabPreviewState();
}

class _TabPreviewState extends State<_TabPreview> {
  var value = RaftConversationTabId.chat;
  var actions = 0;
  @override
  Widget build(BuildContext context) => RaftDensityScope(
    density: widget.density,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RaftConversationTabs(
          tabs: const [
            RaftConversationTab(id: RaftConversationTabId.chat, label: 'Chat'),
            RaftConversationTab(
              id: RaftConversationTabId.tasks,
              label: 'Tasks',
            ),
            RaftConversationTab(
              id: RaftConversationTabId.files,
              label: 'Files',
            ),
          ],
          value: value,
          onChanged: (next) => setState(() => value = next),
        ),
        const RaftConversationDateHeader(label: 'October 8'),
        Align(
          alignment: Alignment.centerRight,
          child: RaftConversationHeaderActions(
            onSearch: () => setState(() => actions++),
            onSettings: () => setState(() => actions++),
            searchLabel: 'Search Conversation',
            settingsLabel: 'Conversation Settings',
          ),
        ),
        Text('Fixture panel: ${value.name}; actions: $actions'),
      ],
    ),
  );
}

class _TaskPreview extends StatefulWidget {
  const _TaskPreview();
  @override
  State<_TaskPreview> createState() => _TaskPreviewState();
}

class _TaskPreviewState extends State<_TaskPreview> {
  var checked = false, receipts = 0;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(child: Center(child: Text('Fixture accepted sends: $receipts'))),
      RaftComposer(
        initialDraft: 'Public draft 中文',
        onSend: (_) async {
          setState(() => receipts++);
          return true;
        },
        taskAction: RaftComposerTaskToggle(
          checked: checked,
          label: 'As task',
          onChanged: (value) => setState(() => checked = value),
        ),
      ),
    ],
  );
}

@RaftPreviews('Composer file drop overlay', size: Size(640, 240))
Widget composerDropOverlayPreview() => Align(
  alignment: Alignment.bottomCenter,
  child: Stack(
    children: [
      RaftComposer(
        initialDraft: 'Release notes draft',
        onImagePick: () {},
        onAttach: () {},
        onSend: (_) async => false,
      ),
      const Positioned.fill(child: RaftComposerDropOverlay()),
    ],
  ),
);

@RaftPreviews('Long mounted chat sidebar', size: Size(320, 560))
Widget longMountedChatSidebarPreview() => const _LongGroupPreview();

class _LongGroupPreview extends StatefulWidget {
  const _LongGroupPreview();
  @override
  State<_LongGroupPreview> createState() => _LongGroupPreviewState();
}

class _LongGroupPreviewState extends State<_LongGroupPreview> {
  bool expanded = true;
  int selected = 0;
  @override
  Widget build(BuildContext context) => CustomScrollView(
    slivers: [
      RaftChatSidebarGroup.sliver(
        kind: RaftChatSidebarGroupKind.channels,
        label: 'Channels',
        count: 1000,
        expanded: expanded,
        hideEmpty: true,
        onExpandedChanged: (value) => setState(() => expanded = value),
        itemBuilder: (context, index) => RaftNavItem(
          key: ValueKey('channel-$index'),
          label: 'Channel $index',
          glyph: RaftGlyph.hash,
          selected: selected == index,
          onTap: () => setState(() => selected = index),
        ),
      ),
    ],
  );
}
