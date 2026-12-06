import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_ui/recipes.dart' as rui;

import 'resource_search.dart' show SearchEntity;
import 'search_highlight.dart';
import 'search_sections.dart' show searchChannelGlyph;
import 'sender_avatar_projection.dart';

/// Source EntityResultRow's one mark at most, in priority order. Channel:
/// Archived, else External (a channel with Guests is External too). Person:
/// Agent, else Guest. Computer: none. The section heading says the kind.
enum SearchEntityMark {
  archived('Archived'),
  external('External'),
  agent('Agent'),
  guest('Guest');

  const SearchEntityMark(this.label);
  final String label;
}

SearchEntityMark? searchEntityMark(SearchEntity entity) {
  final status = entity.status;
  return switch (entity.kind) {
    'channel' when entity.archived => SearchEntityMark.archived,
    'channel' when status != null && (status.external || status.guest) =>
      SearchEntityMark.external,
    'agent' => SearchEntityMark.agent,
    'user' when status?.guest == true => SearchEntityMark.guest,
    _ => null,
  };
}

/// Who the avatars of person and agent rows are looked up in.
typedef SearchAvatarDirectory = ({
  String origin,
  List<Map<String, dynamic>> agents,
  List<Map<String, dynamic>> members,
  Map<String, dynamic>? currentUser,
});

/// Source EntityResultRow, shared by the Search page ([pageLayout]) and the
/// overlay: the kind icon or avatar, the title with its one mark, and the
/// subtitle; a public channel the reader hasn't joined says so before its
/// description.
class SearchEntityRow extends StatelessWidget {
  const SearchEntityRow({
    super.key,
    required this.entity,
    required this.query,
    required this.selected,
    required this.onPressed,
    required this.avatars,
    this.pageLayout = false,
    this.returnHint = false,
  });

  final SearchEntity entity;
  final String query;
  final bool selected, pageLayout, returnHint;
  final VoidCallback onPressed;
  final SearchAvatarDirectory avatars;

  bool get _notJoined =>
      entity.kind == 'channel' && entity.status?.notJoined == true;

  /// A channel's kind icon (Source SearchChannelIcon): External from the
  /// server's status when the row has one, else from the loaded channel.
  Widget Function(double, Color?)? get _channelMark {
    final status = entity.status;
    final external = status != null
        ? status.external || status.guest
        : entity.row['hasExternalRelation'] == true &&
              const {'channel', 'private'}.contains(entity.row['type']);
    return external
        ? (size, color) => RaftExternalChannelMark(size: size, color: color)
        : null;
  }

  RaftGlyph get _glyph => entity.kind == 'computer'
      ? RaftGlyph.monitor
      : searchChannelGlyph(entity.row);

  Widget _leading(BuildContext context, {required bool flat}) {
    if (entity.kind == 'channel' || entity.kind == 'computer') {
      final mark = entity.kind == 'channel' ? _channelMark : null;
      if (!pageLayout || flat) {
        return RaftQuickSwitcherIconBox(
          _glyph,
          searchEntity: pageLayout,
          mark: mark,
        );
      }
      final rt = rui.RaftRecipeTokens(RaftTokens.of(context));
      return Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: rui.RaftSearchEntityRecipe.resolve(tokens: rt).entityIcon
            .decoration(rt),
        child: mark?.call(16, null) ?? RaftIcon(_glyph, size: 16),
      );
    }
    final agent = entity.kind == 'agent';
    final avatarContext = pageLayout
        ? RaftMountedAvatarContext.compactRow
        : RaftMountedAvatarContext.sidebarList;
    // Source: a person's avatar as core's search sent it, else the loaded
    // member's; an agent's is the loaded agent's.
    final server = !agent && entity.avatarUrl != null;
    final projection = projectSenderAvatar(
      origin: avatars.origin,
      senderId: entity.id,
      senderType: agent ? 'agent' : 'user',
      agents: avatars.agents,
      members: server ? const [] : avatars.members,
      currentUser: server ? null : avatars.currentUser,
      carriedAvatarUrl: entity.avatarUrl,
    );
    return RaftAvatar(
      name: entity.title,
      kind: agent ? RaftAvatarKind.agent : RaftAvatarKind.human,
      mountedContext: avatarContext,
      content: RaftAvatarContent(
        name: entity.title,
        kind: agent ? RaftAvatarContentKind.agent : RaftAvatarContentKind.human,
        uploadedUrl: projection.uploadedUrl,
        pixelKey: agent ? projection.pixelKey ?? 'robot' : null,
        fallback: RaftMountedAvatarFallback(
          avatarContext: avatarContext,
          identity: agent
              ? RaftMountedAvatarIdentity.agent
              : RaftMountedAvatarIdentity.human,
          initials: entity.title,
        ),
      ),
    );
  }

  /// Only real data (a handle, a description) is highlighted; a fallback
  /// label is translated.
  String? get _subtitleData => switch (entity.kind) {
    'channel' => null,
    'agent' when entity.subtitle == 'Agent' => null,
    'user' when entity.subtitle == 'Notes to yourself' => null,
    _ => entity.subtitle,
  };

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final recipe = RaftSearchRecipe(t, mobile: false);
    final flat =
        pageLayout && t.option('listGroup.frame', or: 'framed') == 'plain';
    final archivedChannel = entity.kind == 'channel' && entity.archived;
    final titleStyle = flat
        ? recipe.flatEntityTitle
        : recipe.entityTitle.copyWith(fontWeight: FontWeight.w700);
    final subtitleStyle = flat
        ? recipe.flatEntityDescription
        : recipe.metadata.copyWith(
            fontWeight: FontWeight.w400,
            color: pageLayout ? null : t.muted.withValues(alpha: .7),
          );
    final mark = searchEntityMark(entity);
    final description = '${entity.row['description'] ?? ''}';
    final descriptionHit =
        entity.kind == 'channel' &&
        description.isNotEmpty &&
        (SearchHighlight.pattern(query)?.hasMatch(description) ?? false);
    final data = _subtitleData;
    final Widget subtitle;
    if (_notJoined) {
      // Source: the mark in ink, then the description (not the "Channel"
      // fallback) whether or not the query hit it.
      subtitle = SearchHighlight(
        text: description,
        query: query,
        style: subtitleStyle,
        maxLines: 1,
        lead: TextSpan(
          children: [
            TextSpan(
              text: raftText(context, 'Not joined'),
              style: TextStyle(color: t.ui.foreground),
            ),
            if (description.isNotEmpty) const TextSpan(text: ' · '),
          ],
        ),
      );
    } else if (descriptionHit || data != null && data.isNotEmpty) {
      subtitle = SearchHighlight(
        text: descriptionHit ? description : data!,
        query: query,
        style: subtitleStyle,
        maxLines: 1,
      );
    } else {
      subtitle = RaftCssText(
        entity.subtitle.isEmpty ? '' : raftText(context, entity.subtitle),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: subtitleStyle,
      );
    }
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: pageLayout ? recipe.entityContentGap(flat: flat) : 0,
      children: [
        Row(
          spacing: RaftSpace.x2,
          children: [
            Flexible(
              child: SearchHighlight(
                text: entity.title,
                query: query,
                maxLines: 1,
                style: archivedChannel
                    ? titleStyle.copyWith(color: t.ui.foregroundMuted)
                    : titleStyle,
              ),
            ),
            if (mark != null)
              RaftBadge(
                key: ValueKey('search-entity-mark:${mark.name}'),
                label: raftText(context, mark.label),
                appearance: mark == SearchEntityMark.archived
                    ? RaftBadgeRecipeAppearance.soft
                    : RaftBadgeRecipeAppearance.outline,
                variant: mark == SearchEntityMark.archived
                    ? RaftBadgeRecipeVariant.muted
                    : RaftBadgeRecipeVariant.default_,
              ),
          ],
        ),
        subtitle,
      ],
    );
    final row = RaftSearchResultSurface(
      pageLayout: pageLayout,
      entity: true,
      selected: selected,
      onPressed: onPressed,
      child: Row(
        spacing: RaftSpace.x3,
        children: [
          if (pageLayout)
            _leading(context, flat: flat)
          else
            SizedBox.square(
              dimension: RaftQuickSwitcherMetrics.leadingExtent,
              child: _leading(context, flat: flat),
            ),
          Expanded(child: content),
          if (returnHint && selected) const RaftKbd('↵'),
        ],
      ),
    );
    if (!_notJoined) return row;
    return Semantics(
      label: raftFormat(context, '#{name}, not joined', {'name': entity.title}),
      child: row,
    );
  }
}
