part of 'workspace_view.dart';

extension _SidebarWorkspaceGroups on _WorkspaceViewState {
  Widget sidebarInsetSliver({required Widget child}) => SliverPadding(
    padding: RaftLayoutMetrics.sidebarCellPadding,
    sliver: SliverToBoxAdapter(child: child),
  );

  WorkspaceSidebarMenus get sidebarMenus => WorkspaceSidebarMenus(
    context: context,
    w: w,
    currentAuthority: () => mobileAuthority,
    presentation: presentation,
    sidebarDisclosure: sidebarDisclosure,
    rowToast: rowToast,
    setMenuOpenRow: setMenuOpenRow,
    closeConversation: () {
      if (wide) {
        dismissPanel();
      } else {
        select('home');
      }
    },
    createChannel: createChannel,
    createJointChannel: createJointChannel,
    sidebarCanCreateJoint: sidebarCanCreateJoint,
    sidebarCreateJointLabel: sidebarCreateJointLabel,
    openInNewWindow:
        chatObjectWindowsAvailable(
          AppServicesScope.maybeReadOf(context)?.desktopWindows,
          w,
        )
        ? (channel, agent, opener) => channel == null
              ? chooseSidebarAgent(agent, null, inWindow: true, opener: opener)
              : openInChatWindow(
                  channel,
                  () => chooseChannel(channel),
                  opener: opener,
                )
        : null,
  );

  Widget? sidebarChannelLeading(RaftChannel channel) {
    if (!sidebarExternalSectionChannel(channel)) {
      return channelPublicLeading(context, w, channel);
    }
    final tokens = RaftTokens.of(context);
    final selected = w.section == 'chat' && w.channel?.id == channel.id;
    return RaftTooltip(
      message: tr('External channel'),
      child: RaftExternalChannelMark(
        size: 16,
        color:
            tokens.colors[selected
                ? 'foreground-sidebar-item-icon-active'
                : channel.joined
                ? 'foreground-sidebar-item-icon'
                : 'foreground-placeholder'],
      ),
    );
  }

  bool get sidebarCanCreateExternal =>
      const {'owner', 'admin'}.contains(w.server?.string('role'));

  bool get sidebarCanCreateJoint => sidebarCanCreateExternal;

  String get sidebarCreateJointLabel => 'Create external channel';

  Future<void> createJointChannel() => CreateChannelDialog.show(
    context,
    controller: w,
    prefilledVisibility: 'external',
    onCreated: chooseChannel,
  );

  List<Widget> conversationSlivers(
    RaftListAnchor sidebarAnchor,
    ScrollController sidebarScroll,
  ) {
    observeSidebarRows(sidebarAnchor, sidebarScroll);
    return [
      for (final group in sidebarGroups)
        if (group.custom)
          sidebarCustomGroupSliver(
            group: group,
            w: w,
            header: sectionLabel(group.label, group: group),
            expanded: sidebarDisclosure.collapsed[group.id] != true,
            emptyLabel: tr('No conversations'),
            row: (entry, reorderable) =>
                sidebarEntry(entry, custom: true, reorderable: reorderable),
            anchor: sidebarAnchor.controller,
          )
        else
          sidebarGroupSliver(group, sidebarAnchor.controller),
    ];
  }

  /// The rows this build is about to lay out, in order, so the reading anchor
  /// can hold the reader's own row when rows land above it.
  ///
  /// The sections project a live item drag inside their own `ListenableBuilder`
  /// ([SidebarDrag.project]); while one is in flight the reader is acting on
  /// the list, which is their own reordering to see.
  void observeSidebarRows(
    RaftListAnchor sidebarAnchor,
    ScrollController sidebarScroll,
  ) {
    if (SidebarDrag.active) return;
    final joinedOnly = sidebarDisclosure.joinedChannelsOnly;
    sidebarAnchor.observe(
      view: (
        w.server?.id,
        // The reader's own choices decide which rows are listed and in what
        // order, and none of them is a push: the disclosure store counts its
        // own changes (a collapsed section, joined-only), and each section
        // reports the sort it is listed in.
        sidebarDisclosure.revision,
        [
          for (final group in sidebarGroups)
            '${group.id}=${sidebarGroupSortMode(group, w.sidebarOrder)}',
        ].join(','),
      ),
      keys: [
        for (final group in sidebarGroups)
          if (sidebarDisclosure.collapsed[group.id] != true)
            for (final entry in sidebarShownEntries(group, joinedOnly))
              entry.key,
      ],
      position: sidebarScroll.hasClients ? sidebarScroll.position : null,
    );
  }

  Widget? groupAttention(SidebarGroup group, Iterable<SidebarEntry> entries) {
    final unread = w.conversationReads.unread;
    final hasUnread = entries.any((entry) {
      final channel = entry.channel;
      return channel != null &&
          !channel.flag('activityMuted') &&
          (unread[channel.id] ?? entry.loungeUnread) > 0;
    });
    return sidebarDisclosure.collapsed[group.id] == true && hasUnread
        ? const RaftAttentionDot(key: ValueKey('sidebar-section-unread-dot'))
        : null;
  }

  Widget sidebarGroupSliver(
    SidebarGroup group,
    RaftReadingAnchorController anchor,
  ) {
    final joinedOnly = sidebarDisclosure.joinedChannelsOnly;
    final entries = sidebarShownEntries(group, joinedOnly);
    final externalGroup = group.id == 'system:joint';
    return sidebarSystemGroupSliver(
      group: group,
      entries: entries,
      w: w,
      label: tr(group.label),
      kind: switch (group.id) {
        'system:pinned' => RaftChatSidebarGroupKind.pinned,
        'system:joint' => RaftChatSidebarGroupKind.joint,
        'system:dms' => RaftChatSidebarGroupKind.directMessages,
        _ => RaftChatSidebarGroupKind.channels,
      },
      expanded: sidebarDisclosure.collapsed[group.id] != true,
      hideEmpty: externalGroup || presentation.value.hideEmptySections,
      revealEmptyDropTarget: !externalGroup,
      loading: w.loading,
      emptyLabel: switch (group.id) {
        'system:pinned' => tr('Drag channels or DMs here to pin'),
        'system:joint' => tr('No external channels yet'),
        'system:channels' => tr(
          joinedOnly ? 'No joined channels' : 'No channels yet',
        ),
        _ => '',
      },
      anchor: anchor,
      onExpandedChanged: (expanded) =>
          sidebarDisclosure.setExpanded(mobileAuthority, group.id, expanded),
      attention: groupAttention(group, entries),
      actions: sidebarGroupActions(group),
      onOpenMenu: (at) => sidebarMenus.openSectionMenu(at, group),
      row: (entry, reorderable) => sidebarEntry(
        entry,
        pinned: group.id == 'system:pinned',
        reorderable: reorderable,
      ),
    );
  }

  RaftNavItem sidebarLoungeRow(SidebarEntry entry) {
    final channel = entry.channel!;
    final agentId = channel.loungeAgentId!;
    final name = loungeAgentName(w, channel);
    final agent = w.services.entityDirectory.agent(agentId);
    final face = projectSenderAvatar(
      origin: w.client.origin,
      senderId: agentId,
      senderType: 'agent',
      agents: [?agent],
      members: const [],
    );
    final liveUnread = w.conversationReads.unread[channel.id];
    final scope = mobileAuthority;
    return RaftNavItem(
      key: ValueKey('sidebar-channel-${channel.id}'),
      label: entry.label,
      conversationKind: RaftConversationNavKind.directMessage,
      leading: RaftLoungeAvatar(
        name: name,
        avatarContext: RaftMountedAvatarContext.sidebarList,
        content: RaftAvatarContent(
          name: name,
          kind: RaftAvatarContentKind.agent,
          uploadedUrl: face.uploadedUrl,
          pixelKey: face.pixelKey,
          fallback: const RaftMountedAvatarFallback(
            avatarContext: RaftMountedAvatarContext.sidebarList,
            identity: RaftMountedAvatarIdentity.agent,
          ),
        ),
      ),
      menuOpen: menuOpenRow == 'c:${channel.id}',
      onContextMenu: (at) => sidebarMenus.openLoungeMenu(at, entry),
      selected: w.section == 'chat' && w.channel?.id == channel.id,
      unread: liveUnread ?? entry.loungeUnread,
      markedUnread: w.conversationReads.marks.contains(channel.id),
      mention:
          SidebarRowReads.of(w, channel).mention ||
          (liveUnread == null && entry.loungeMentioned),
      activityMuted: channel.flag('activityMuted'),
      onTap: () {
        if (scope != mobileAuthority) return;
        Future<void> open() => w.channelById(channel.id) != null
            ? chooseChannel(channel, expectedScope: scope)
            : w.jumpToMessage(channel.id, null);
        unawaited(newWindowClick ? openInChatWindow(channel, open) : open());
      },
    );
  }
}
