// The Artifacts home's row menu and the reader's own answers from it (Web
// v1.45 ArtifactHomeMenu.tsx `ArtifactMenuContent`, useArtifactHomeGroups.ts
// own settles and follows, artifactOwnFollows.ts `withOwnFollows`,
// artifactSettled.ts `withOwnSettles`).
//
// Web's menu: Open, Open in new page (or window), Copy link, Follow or
// Unfollow, then Settle or Unsettle where the server has Settled. This app
// has no other page to open an Artifact in, so Open in new page is not here.
import 'package:flutter/gestures.dart' show kSecondaryButton;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:raft_ui/raft_ui.dart';

import 'artifact_abuse_report.dart' show artifactReadsAsOutsider;
import 'artifact_dashboard_data.dart';
import 'artifact_models.dart';

/// A home tile or row as its menu's trigger: a right click, a long press,
/// Shift+F10 or the context menu key while it has focus. [onMenu] gets where
/// the menu opens (global).
class ArtifactHomeMenuTrigger extends StatelessWidget {
  const ArtifactHomeMenuTrigger({
    super.key,
    required this.onMenu,
    required this.child,
  });

  final ValueChanged<Offset> onMenu;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    void fromKeyboard() {
      final box = context.findRenderObject();
      if (box is RenderBox && box.hasSize) {
        onMenu(box.localToGlobal(Offset(0, box.size.height / 2)));
      }
    }

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.f10, shift: true):
            fromKeyboard,
        const SingleActivator(LogicalKeyboardKey.contextMenu): fromKeyboard,
      },
      child: Listener(
        // A right click opens it where it was pressed (Web `contextmenu`).
        onPointerDown: (event) {
          if ((event.buttons & kSecondaryButton) != 0) onMenu(event.position);
        },
        child: GestureDetector(
          onLongPressStart: (details) => onMenu(details.globalPosition),
          child: child,
        ),
      ),
    );
  }
}

/// Web `showFollow`: the card says whether the reader follows it, and they
/// read it in its own server.
bool artifactHomeOffersFollow(ArtifactCard card) =>
    card.following != null && !artifactReadsAsOutsider(card);

/// The menu's items (Web `ArtifactMenuContent` on the home page): Settle or
/// Unsettle only where [settledEnabled]. [onFollow] or [onSettle] null: that
/// one is being asked, and waits (disabled).
Widget artifactHomeMenuContent(
  BuildContext context, {
  required ArtifactCard card,
  required bool settledEnabled,
  required VoidCallback onOpen,
  required VoidCallback onCopyLink,
  required VoidCallback? onFollow,
  required VoidCallback? onSettle,
  required VoidCallback onDismiss,
}) {
  String tr(String value) => raftText(context, value);
  final following = card.following == true;
  final settled = card.settlement?.settled != null;
  return RaftContextMenuContent(
    onDismiss: onDismiss,
    entries: [
      RaftContextMenuContentItem(
        itemKey: const Key('artifacts-home-menu-open'),
        label: tr('Open'),
        glyph: RaftGlyph.panelRightOpen,
        onPressed: onOpen,
      ),
      const RaftContextMenuContentSeparator(),
      RaftContextMenuContentItem(
        itemKey: const Key('artifacts-home-menu-copy-link'),
        label: tr('Copy link'),
        glyph: RaftGlyph.link,
        onPressed: onCopyLink,
      ),
      if (artifactHomeOffersFollow(card))
        RaftContextMenuContentItem(
          itemKey: const Key('artifacts-home-menu-follow'),
          label: tr(following ? 'Unfollow' : 'Follow'),
          glyph: following
              ? RaftGlyph.unfollowArtifact
              : RaftGlyph.followArtifact,
          onPressed: onFollow,
        ),
      if (settledEnabled && card.settlement != null) ...[
        const RaftContextMenuContentSeparator(),
        RaftContextMenuContentItem(
          itemKey: const Key('artifacts-home-menu-settle'),
          label: tr(settled ? 'Unsettle' : 'Settle'),
          glyph: settled ? RaftGlyph.undo2 : RaftGlyph.circleCheck,
          onPressed: onSettle,
        ),
      ],
    ],
  );
}

/// The reader's own settles, unsettles and follows on the home's rows, kept
/// until the rows are read for other filters or another server (Web
/// `OwnAnswers`): a read that keeps the rows keeps them too.
class ArtifactHomeAnswers {
  final _settled = <String, ArtifactSettled?>{};
  final _follows = <String, bool>{};

  /// Unfollowed under Relevant to me, where they stood (Web
  /// `RetainedUnfollowedItem`): the server drops them from that list, the
  /// page keeps them in place until it is read again.
  final _retained = <String, ({ArtifactDashboardRow row, String? after})>{};

  /// Being asked: a second press waits for the first's answer.
  final settling = <String>{}, following = <String>{};

  void clear() {
    _settled.clear();
    _follows.clear();
    _retained.clear();
  }

  void settled(String id, ArtifactSettled? settled) => _settled[id] = settled;

  /// [rows]: what the home shows, for where an unfollowed one stood.
  void followed(String id, bool following, List<ArtifactDashboardRow> rows) {
    _follows[id] = following;
    if (following) return;
    final at = rows.indexWhere((row) => row.card.id == id);
    if (at >= 0) {
      _retained[id] = (
        row: rows[at],
        after: at > 0 ? rows[at - 1].card.id : null,
      );
    }
  }

  /// [rows] with these answers on them; under [relevant], the unfollowed
  /// ones a read dropped are put back where they were, followed again or
  /// not, their news cleared while unfollowed unless they mention the
  /// reader (Web `mergeRetainedUnfollowed`, useArtifactHomeGroups.ts:60-71).
  List<ArtifactDashboardRow> apply(
    List<ArtifactDashboardRow> rows, {
    required bool relevant,
  }) {
    if (_settled.isEmpty && _follows.isEmpty) return rows;
    final merged = [...rows];
    if (relevant) {
      final present = {for (final row in rows) row.card.id};
      for (final MapEntry(key: id, value: kept) in _retained.entries) {
        final following = _follows[id];
        if (present.contains(id) || following == null) continue;
        final row = kept.row;
        final anchor = kept.after == null
            ? -1
            : merged.indexWhere((other) => other.card.id == kept.after);
        merged.insert(anchor + 1, (
          card: row.card,
          openedAt: row.openedAt,
          news: following || row.news.mentioned
              ? row.news
              : (mentioned: false, updated: false, comments: 0),
        ));
        present.add(id);
      }
    }
    return [
      for (final row in merged)
        switch ((_settled.containsKey(row.card.id), _follows[row.card.id])) {
          (false, null) => row,
          (final settled, final following) => (
            card:
                (settled
                        ? row.card.withSettled(_settled[row.card.id])
                        : row.card)
                    .copyWith(following: following),
            openedAt: row.openedAt,
            news: row.news,
          ),
        },
    ];
  }
}
