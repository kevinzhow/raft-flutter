// What links to this Artifact (#336 step 2's "Linked from"), as the Details
// draws it: the Artifact's original message first, then the Artifacts whose
// current version links it, then the discussions it is talked about in.
//
// The counting and grouping rules are Web's, rule for rule. A discussion, not
// a message, is the unit: a reader asks where the Artifact is talked about,
// and a thread that links it four times is one place.
//
// What this port leaves out of the model, and why:
//
//  - `backlinksPlace` chooses between a strip at the content's foot and a
//    block under content Raft draws itself. This surface has one placement,
//    so there is nothing to place.
//  - `BACKLINKS_FIRST_REPLIES` and the reply tree: a row here is one
//    discussion and the one message it opens, so no replies are listed under
//    it and there is no "N more replies".
//  - `backlinkDiscussionCount` has no caller in Web v1.45 either, only its
//    own test (`artifactBacklinksModel.test.ts:155`).
//  - `isOriginBacklinkDiscussion` is inlined into
//    [partitionBacklinkDiscussions], which is its only caller in Web too.
//
// Source: packages/web/src/apps/artifacts/{artifactBacklinksModel.ts,
// ArtifactBacklinksList.tsx,ArtifactBacklinksProvider.tsx} and
// packages/shared/src/webArtifactsContract.ts at v1.45.0 (8a89bcc6).
import 'dart:math' show max;

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart' show RaftChannel;
import 'package:raft_ui/raft_ui.dart';

import '../activity_row_label.dart' show formatTaskConversationRef;
import 'artifact_models.dart';
import 'artifact_text.dart';

/// How many rows a group lists before its "Show all N". Web
/// `BACKLINKS_FIRST_ROWS`.
const backlinksFirstRows = 5;

/// The largest count said as a number; past it the count is "999+". Web
/// `BACKLINKS_COUNT_SHOWN_MAX`.
const _backlinksCountShownMax = 999;

/// One chat message of the answer's `discussions`: a message that links the
/// Artifact, or the Artifact's own original message (`isOrigin`, which may
/// carry no link in its text where the Artifact was saved from an attachment
/// or the link was edited out). Web `ArtifactBacklinkMessage`.
@immutable
class ArtifactBacklinkMessage {
  const ArtifactBacklinkMessage({
    required this.messageId,
    required this.conversationId,
    this.threadRootId,
    this.taskId,
    this.taskNumber,
    this.threadRootExcerpt,
    this.author,
    this.createdAt = '',
    this.excerpt = '',
    this.isOrigin = false,
    this.originVia,
    this.linksIt,
  });

  static ArtifactBacklinkMessage? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['messageId'], conversation = json['conversationId'];
    if (id is! String || conversation is! String) return null;
    final task = json['task'], root = json['threadRoot'];
    final author = json['author'];
    final links = json['linksIt'];
    return ArtifactBacklinkMessage(
      messageId: id,
      conversationId: conversation,
      threadRootId: json['threadRootId'] is String
          ? json['threadRootId'] as String
          : null,
      taskId: task is Map && task['taskId'] is String
          ? task['taskId'] as String
          : null,
      taskNumber: task is Map && task['taskNumber'] is num
          ? (task['taskNumber'] as num).toInt()
          : null,
      threadRootExcerpt: root is Map && root['excerpt'] is String
          ? root['excerpt'] as String
          : null,
      author: author is Map ? ArtifactActor.fromJson(author) : null,
      createdAt: json['createdAt'] is String ? json['createdAt'] as String : '',
      excerpt: json['excerpt'] is String ? json['excerpt'] as String : '',
      isOrigin: json['isOrigin'] == true,
      originVia: json['originVia'] is String
          ? json['originVia'] as String
          : null,
      linksIt: links is bool ? links : null,
    );
  }

  final String messageId;

  /// The top-level conversation the reader reads it in; a thread reply's and a
  /// task conversation's message both carry their parent conversation.
  final String conversationId;

  /// For a reply in a thread: the message the thread hangs off.
  final String? threadRootId;

  /// The task this message belongs to, where it is a task conversation's: its
  /// id tells two tasks of one conversation apart, and its number names it.
  final String? taskId;
  final int? taskNumber;

  /// What the message the thread hangs off says now, which names the
  /// discussion as message search names a thread by its parent. Null where the
  /// answer does not say (gone, past the reader's history window, an older
  /// Server).
  final String? threadRootExcerpt;

  /// Null for a sender Raft names no one here (a person of a connected
  /// external workspace): the row says "Someone".
  final ArtifactActor? author;

  /// The wire's own instant, compared as text, as Web's `newestBacklinkMessage`
  /// compares it: the route answers UTC ISO-8601, where the text order is the
  /// time order.
  final String createdAt;

  /// The message's text now, on one line, without the Artifact's own address
  /// where it is written bare. Empty for a link-only message, which the row
  /// says in words instead ([backlinkEmptyFallbackFile]).
  final String excerpt;

  /// This message is the Artifact's original message, always placed first.
  final bool isOrigin;

  /// How the Artifact originated from it (`attachment`, `share`, `link`).
  /// Only on an `isOrigin` row.
  final String? originVia;

  /// On an `isOrigin` row: whether its own text links the Artifact. Null off
  /// an origin row, where it always does.
  final bool? linksIt;
}

/// One group of the answer: the newest [items] (the route's own page limit),
/// how many there are for this reader ([total], at most the server's count
/// cap) and whether the count stopped at it. [items] may be fewer than [total]
/// says even under the limit: something that stopped linking the Artifact
/// since it was counted is left out of the page. Web `ArtifactBacklinkGroup`.
@immutable
class ArtifactBacklinkGroup<T> {
  const ArtifactBacklinkGroup({
    this.items = const [],
    this.total = 0,
    this.capped = false,
  });

  final List<T> items;
  final int total;
  final bool capped;
}

/// What the backlinks route answered. Web `ArtifactWebBacklinks`.
@immutable
class ArtifactBacklinks {
  const ArtifactBacklinks({
    this.documents = const ArtifactBacklinkGroup<ArtifactCard>(),
    this.discussions = const ArtifactBacklinkGroup<ArtifactBacklinkMessage>(),
  });

  /// Null for an answer not of its shape — both groups' `items` must be lists
  /// — because nothing is said of backlinks then, as Web's
  /// `useArtifactBacklinks` keeps null for it.
  static ArtifactBacklinks? fromJson(Object? json) {
    if (json is! Map) return null;
    final documents = json['documents'], discussions = json['discussions'];
    if (documents is! Map ||
        documents['items'] is! List ||
        discussions is! Map ||
        discussions['items'] is! List) {
      return null;
    }
    return ArtifactBacklinks(
      documents: ArtifactBacklinkGroup(
        items: [
          for (final row in documents['items'] as List)
            ?ArtifactCard.fromJson(row),
        ],
        total: documents['total'] is num
            ? (documents['total'] as num).toInt()
            : 0,
        capped: documents['capped'] == true,
      ),
      discussions: ArtifactBacklinkGroup(
        items: [
          for (final row in discussions['items'] as List)
            ?ArtifactBacklinkMessage.fromJson(row),
        ],
        total: discussions['total'] is num
            ? (discussions['total'] as num).toInt()
            : 0,
        capped: discussions['capped'] == true,
      ),
    );
  }

  /// Other Artifacts whose current version links this one, newest first.
  final ArtifactBacklinkGroup<ArtifactCard> documents;

  /// Chat messages that link it, newest first, the readable original message
  /// pinned first; always empty for a reader outside the Artifact's server.
  /// `total` counts the distinct discussions they are in, a thread once.
  final ArtifactBacklinkGroup<ArtifactBacklinkMessage> discussions;
}

/// What "Linked from" draws, once there is anything to draw: how many link
/// the Artifact as the count says it ("12", "999+"), the Artifacts that link
/// it, and the discussions the reader's own channel list can name — Web
/// `ArtifactBacklinksState`'s `countText`, `backlinks.documents.items` and
/// `discussions`, without the placement and the open state this port has no
/// use for. Null on the Details means no section at all.
@immutable
class ArtifactBacklinksShown {
  const ArtifactBacklinksShown({
    required this.countText,
    required this.documents,
    required this.discussions,
  });

  /// The answer as the surface shows it, or null where it shows nothing: the
  /// read is out, it failed or was refused, nothing links the Artifact, or
  /// the reader's own channel list names none of the discussions on the page
  /// ([backlinksShown]). Web `ArtifactBacklinksProvider`'s value.
  ///
  /// [nameOf] is that list (`w.channelById`, over the loaded channels and
  /// DMs): the one thing that decides which discussions are listed, and so
  /// what the count counts.
  static ArtifactBacklinksShown? of(
    ArtifactBacklinks? backlinks,
    RaftChannel? Function(String conversationId) nameOf,
  ) {
    if (backlinks == null) return null;
    final discussions = namedBacklinkMessages(
      backlinks.discussions.items,
      nameOf,
    );
    // Counted by discussion, as listed: a thread once.
    final named = countBacklinkDiscussions([
      for (final item in discussions) item.message,
    ]);
    if (!backlinksShown(backlinks, named)) return null;
    final total = backlinksTotal(backlinks, named);
    return ArtifactBacklinksShown(
      countText: backlinksCountText(total.count, total.capped),
      documents: backlinks.documents.items,
      discussions: discussions,
    );
  }

  final String countText;
  final List<ArtifactCard> documents;
  final List<NamedBacklinkMessage> discussions;
}

/// A count as "Linked from N" says it (Web `backlinksCountText`): the number,
/// or "999+" past 999 and where the server stopped counting.
String backlinksCountText(int count, bool capped) =>
    capped || count > _backlinksCountShownMax
    ? '$_backlinksCountShownMax+'
    : '$count';

/// The discussion a message is in (Web `discussionKey`): its thread, by the
/// message it hangs off, or itself outside one. A task conversation's message
/// is its own discussion, by the task it belongs to.
String _discussionKey(ArtifactBacklinkMessage message) {
  final task = message.taskId;
  if (task != null) {
    return '${message.conversationId}:task:$task:${message.messageId}';
  }
  return '${message.conversationId}:'
      '${message.threadRootId ?? message.messageId}';
}

/// How many discussions [messages] are in, which is what "Linked from"
/// counts. Web `countBacklinkDiscussions`.
int countBacklinkDiscussions(List<ArtifactBacklinkMessage> messages) =>
    messages.map(_discussionKey).toSet().length;

/// How many link the Artifact as this reader is shown it, both groups
/// together (Web `backlinksTotal`): the documents' count, and the
/// discussions' less those on the page the reader's own channel list cannot
/// name ([named]: how many discussions of `discussions.items` it names), so
/// the count says what the list lists and never how many references the
/// reader cannot see. Where the page has discussions and the reader can name
/// none of them, those past the page are not counted either: they are most
/// likely unnamed too. `capped` where either group's count stopped at the
/// server's cap, the discussions' only while they are counted.
({int count, bool capped}) backlinksTotal(
  ArtifactBacklinks backlinks,
  int named,
) {
  final documents = backlinks.documents, discussions = backlinks.discussions;
  final onPage = countBacklinkDiscussions(discussions.items);
  final unnamed = max(0, onPage - named);
  final count = onPage > 0 && named == 0
      ? 0
      : max(named, discussions.total - unnamed);
  return (
    count: documents.total + count,
    capped: documents.capped || (count > 0 && discussions.capped),
  );
}

/// Whether the surface says anything at all (Web `backlinksShown`): there are
/// rows to list — the documents, and the discussions the reader's own channel
/// list names — and the count is above zero, so the section never opens onto
/// nothing. A read that is out, a failure and an empty answer all say nothing.
bool backlinksShown(ArtifactBacklinks? backlinks, int named) =>
    backlinks != null &&
    backlinks.documents.items.length + named > 0 &&
    backlinksTotal(backlinks, named).count > 0;

/// A group's rows as listed (Web `backlinksRows`): the first
/// [backlinksFirstRows], or all the page's once "Show all" was pressed
/// ([all]); `more` is what "Show all N" says, the rows it would show, and 0
/// where there is no more.
({List<T> rows, int more}) backlinksRows<T>(List<T> items, bool all) =>
    all || items.length <= backlinksFirstRows
    ? (rows: items, more: 0)
    : (rows: items.sublist(0, backlinksFirstRows), more: items.length);

/// A message with the conversation it is in, as the reader's own list names
/// it. Web `NamedBacklinkMessage`.
@immutable
class NamedBacklinkMessage {
  const NamedBacklinkMessage({
    required this.message,
    required this.conversation,
  });

  final ArtifactBacklinkMessage message;
  final RaftChannel conversation;
}

/// The messages the reader's own channel list can name, in order (Web
/// `namedBacklinkMessages`). A message in a conversation it cannot name is
/// left out: never an id, never a name from anywhere else.
List<NamedBacklinkMessage> namedBacklinkMessages(
  List<ArtifactBacklinkMessage> items,
  RaftChannel? Function(String conversationId) nameOf,
) => [
  for (final message in items)
    if (nameOf(message.conversationId) case final conversation?)
      NamedBacklinkMessage(message: message, conversation: conversation),
];

/// One discussion: the message it hangs off and the thread under it. Named by
/// the message that opened it — [opening] where that message links the
/// Artifact itself, so it is a row of the answer with its sender; else
/// [rootExcerpt], what a reply says of the message its thread hangs off, which
/// is a title and not a reference. Web `BacklinkDiscussion` without its
/// `key`-as-field; built up by [groupBacklinkDiscussions], read by
/// [resolveBacklinkRow].
class BacklinkDiscussion {
  BacklinkDiscussion({
    required this.key,
    required this.conversation,
    required this.taskNumber,
  });

  /// Its identity among the page's discussions, and this row's test key.
  final String key;
  final RaftChannel conversation;

  /// The task whose conversation this discussion is in, else null.
  final int? taskNumber;

  /// The message the discussion hangs off, where that message links the
  /// Artifact itself.
  NamedBacklinkMessage? opening;

  /// What the message the thread hangs off says, from the first reply that
  /// carried it.
  String? rootExcerpt;

  /// The thread's replies that link the Artifact, newest first as the route
  /// answers them.
  final replies = <NamedBacklinkMessage>[];
}

/// The discussions of [named], each where its newest linking message is (Web
/// `groupBacklinkDiscussions`): a thread's replies together with the message
/// that opened it where that links the Artifact too, every other message a
/// discussion of its own.
List<BacklinkDiscussion> groupBacklinkDiscussions(
  List<NamedBacklinkMessage> named,
) {
  final discussions = <BacklinkDiscussion>[];
  final byKey = <String, BacklinkDiscussion>{};
  for (final item in named) {
    final message = item.message;
    final key = _discussionKey(message);
    var discussion = byKey[key];
    if (discussion == null) {
      discussion = BacklinkDiscussion(
        key: key,
        conversation: item.conversation,
        taskNumber: message.taskNumber,
      );
      byKey[key] = discussion;
      discussions.add(discussion);
    }
    if (message.threadRootId != null) {
      discussion.replies.add(item);
      discussion.rootExcerpt ??= message.threadRootExcerpt;
    } else {
      discussion.opening = item;
    }
  }
  return discussions;
}

/// The Artifact's own original message apart from the rest (Web
/// `partitionBacklinkDiscussions`): its discussion is listed first of all,
/// ahead of both Documents and Discussions. Web's one-line
/// `isOriginBacklinkDiscussion` is inlined here, as this is its only caller
/// there too.
({List<BacklinkDiscussion> origin, List<BacklinkDiscussion> others})
partitionBacklinkDiscussions(List<BacklinkDiscussion> discussions) {
  final origin = <BacklinkDiscussion>[];
  final others = <BacklinkDiscussion>[];
  for (final discussion in discussions) {
    final isOrigin =
        discussion.opening?.message.isOrigin == true ||
        discussion.replies.any((item) => item.message.isOrigin);
    (isOrigin ? origin : others).add(discussion);
  }
  return (origin: origin, others: others);
}

/// What a row whose excerpt is empty says instead, so it is never a bare name
/// (Web `backlinkEmptyFallback`). True: "Shared a file", an attachment origin
/// that does not link the Artifact in its own text. False: "Shared the link",
/// every linking message, a bare-link share or link origin among them.
bool backlinkEmptyFallbackFile(ArtifactBacklinkMessage message) =>
    message.isOrigin &&
    message.originVia == 'attachment' &&
    message.linksIt != true;

/// Web `messageLinksArtifact`: whether this message's own text links the
/// Artifact. Only an origin row can say it does not.
bool _linksArtifact(ArtifactBacklinkMessage message) =>
    message.linksIt ?? !(message.isOrigin && message.originVia == 'attachment');

/// Web `newestBacklinkMessage`.
NamedBacklinkMessage? _newest(List<NamedBacklinkMessage> items) {
  NamedBacklinkMessage? newest;
  for (final item in items) {
    if (newest == null ||
        item.message.createdAt.compareTo(newest.message.createdAt) > 0) {
      newest = item;
    }
  }
  return newest;
}

/// One backlink row: a message, or a thread. Web
/// `resolveBacklinkDiscussionLayout`'s `headerOpening`, `threadTitle` and
/// `headerTarget` (`artifactBacklinksModel.ts:236-268`); its `replies` is left
/// out, this surface draws no reply tree.
@immutable
class ArtifactBacklinkRow {
  const ArtifactBacklinkRow({this.opening, required this.title, this.target});

  /// The message this row *is*, where no reply is the Artifact's original
  /// message: the row shows its author, its excerpt and when
  /// (`ArtifactBacklinksList.tsx:237,244-247`).
  final NamedBacklinkMessage? opening;

  /// Where [opening] is null a reply is the origin, so the opening message
  /// serves as the thread's name instead and the row is a thread: the thread
  /// glyph and this title (`:239-242,248`). "Thread" where it is empty.
  final String title;

  /// The message the row opens (`headerTarget`). Null: there is nothing to
  /// open, and the row is drawn as plain text.
  final NamedBacklinkMessage? target;
}

/// How one discussion is drawn (Web `resolveBacklinkDiscussionLayout`), in
/// two shapes:
///
/// - No reply is the Artifact's original message: the row is the message that
///   opened the discussion, and it opens that message — or, where no message
///   opened it (a thread whose root does not itself link the Artifact), it is
///   a thread named by the root and opens the newest reply that links the
///   Artifact, falling back to the newest reply.
/// - A reply is the origin: the row is always the thread's title, so the
///   opening message is the name and never also a row, and it opens the
///   newest message of the thread that links the Artifact — the opening
///   message among them — falling back to the newest of them all.
ArtifactBacklinkRow resolveBacklinkRow(BacklinkDiscussion discussion) {
  final opening = discussion.opening;
  final replies = discussion.replies;
  final originReply = replies
      .where((item) => item.message.isOrigin)
      .firstOrNull;
  if (originReply == null) {
    return ArtifactBacklinkRow(
      opening: opening,
      title: discussion.rootExcerpt ?? '',
      target:
          opening ??
          _newest([
            for (final item in replies)
              if (_linksArtifact(item.message)) item,
          ]) ??
          _newest(replies),
    );
  }
  // The opening message is the thread's name alone where a reply is the
  // origin, so it is never both the name and a row; the origin reply leads
  // the rest, newest first.
  final rest = [
    for (final item in replies)
      if (item != originReply) item,
  ]..sort((a, b) => b.message.createdAt.compareTo(a.message.createdAt));
  final ordered = [originReply, ...rest];
  final linking = [
    if (opening != null && _linksArtifact(opening.message)) opening,
    for (final item in ordered)
      if (_linksArtifact(item.message)) item,
  ];
  return ArtifactBacklinkRow(
    title: opening?.message.excerpt ?? discussion.rootExcerpt ?? '',
    target: _newest(linking) ?? _newest(ordered),
  );
}

/// Where a discussion is, in the words this app already uses for a message's
/// conversation (the viewer's own `_collectionMeta`: "#design", or a DM's
/// peer), which is Web's `useArtifactHomeText` of a `conversation` home. A
/// task conversation's message says the one task address instead
/// (`formatTaskConversationRef`), as Web's `useConversationText` does; an
/// Agent Lounge's task is named by its channel here, because naming it by its
/// agent needs a lookup this row has no business making.
String artifactBacklinkWhere(BacklinkDiscussion discussion) {
  final conversation = discussion.conversation;
  if (discussion.taskNumber case final number?) {
    return formatTaskConversationRef(
      taskNumber: number,
      channelName: conversation.name,
      channelType: conversation.type,
      dmPeerName: conversation.peerLabel,
    );
  }
  if (conversation.type == 'dm') return conversation.peerLabel;
  return conversation.name.isEmpty ? '' : '#${conversation.name}';
}

/// Web `ArtifactBacklinksList`: the Artifact's original message first, with
/// no heading and never folded, then Documents, then Discussions, each group
/// its first [backlinksFirstRows] rows and "Show all N" in place for the rest
/// of the page the route answered.
///
/// A row that opens something closes the Details first (its [onOpenDocument]
/// and [onOpenMessage] do), as Web's `onOpened` does. A row with nothing to
/// open, and a host that opens nothing, leave the row plain text.
class ArtifactBacklinksBody extends StatefulWidget {
  const ArtifactBacklinksBody({
    super.key,
    required this.documents,
    required this.discussions,
    this.onOpenDocument,
    this.onOpenMessage,
  });

  /// Other Artifacts whose current version links this one.
  final List<ArtifactCard> documents;

  /// The messages of the page the reader's own channel list can name, in the
  /// route's order; grouped into discussions here.
  final List<NamedBacklinkMessage> discussions;

  final void Function(ArtifactCard card)? onOpenDocument;
  final void Function(ArtifactBacklinkMessage message)? onOpenMessage;

  @override
  State<ArtifactBacklinksBody> createState() => _ArtifactBacklinksBodyState();
}

class _ArtifactBacklinksBodyState extends State<ArtifactBacklinksBody> {
  /// Each group's fold, closed at first and never remembered, as Web's own
  /// `all` state is.
  bool _allDocuments = false, _allDiscussions = false;

  @override
  Widget build(BuildContext context) {
    final grouped = partitionBacklinkDiscussions(
      groupBacklinkDiscussions(widget.discussions),
    );
    final documents = backlinksRows(widget.documents, _allDocuments);
    final discussions = backlinksRows(grouped.others, _allDiscussions);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: RaftSpace.x4,
      children: [
        // The original message leads the whole list, with no heading of its
        // own and never folded.
        if (grouped.origin.isNotEmpty)
          Column(
            key: const ValueKey('artifact-backlinks-origin'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final discussion in grouped.origin)
                _discussionRow(context, discussion),
            ],
          ),
        if (documents.rows.isNotEmpty)
          _group(
            context,
            id: 'documents',
            title: raftText(context, 'Documents'),
            more: documents.more,
            onShowAll: () => setState(() => _allDocuments = true),
            rows: [
              for (final card in documents.rows) _documentRow(context, card),
            ],
          ),
        if (discussions.rows.isNotEmpty)
          _group(
            context,
            id: 'discussions',
            title: raftText(context, 'Discussions'),
            more: discussions.more,
            onShowAll: () => setState(() => _allDiscussions = true),
            rows: [
              for (final discussion in discussions.rows)
                _discussionRow(context, discussion),
            ],
          ),
      ],
    );
  }

  /// One group: its heading, its rows, then "Show all N" while some are
  /// folded (Web's `Group`).
  Widget _group(
    BuildContext context, {
    required String id,
    required String title,
    required int more,
    required VoidCallback onShowAll,
    required List<Widget> rows,
  }) => Column(
    key: ValueKey('artifact-backlinks-$id'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    spacing: RaftSpace.x1,
    children: [
      RaftSectionEyebrow(title),
      ...rows,
      if (more > 0)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: RaftTextLink(
            key: ValueKey('artifact-backlinks-$id-all'),
            label: raftFormat(context, 'Show all {count}', {'count': more}),
            variant: RaftTextLinkVariant.strong,
            typeStyle: RaftTokens.of(context).scale(RaftTypeScale.caption),
            onPressed: onShowAll,
          ),
        ),
    ],
  );

  /// Web's `DocumentRow`: the kind's glyph, the Artifact's title, and under it
  /// where it lives, who it names and when it last changed, as the cards'
  /// lists say it. Opening one opens it where the viewer itself is.
  Widget _documentRow(BuildContext context, ArtifactCard card) {
    final t = RaftTokens.of(context);
    final open = widget.onOpenDocument;
    final line = [
      artifactScopeLabel(
        context,
        card.home,
        fromAnotherServer: card.fromAnotherServer,
        prefixChannel: true,
      ),
      artifactActorName(context, card.author),
      artifactRelativeTime(context, card.updatedAt),
    ].where((part) => part.isNotEmpty).join(' · ');
    return RaftListRow(
      key: ValueKey('artifact-backlinks-document-${card.id}'),
      variant: RaftListRowVariant.entry,
      interactive: open != null,
      onPressed: open == null ? null : () => open(card),
      children: [
        RaftIcon(artifactKindGlyph(card.kind), color: t.ui.foregroundMuted),
        RaftListRowBody(
          children: [
            RaftListRowTitle(card.title),
            if (line.isNotEmpty) RaftListRowDescription(line),
          ],
        ),
      ],
    );
  }

  /// Web's `Discussion` header row, in its two shapes
  /// ([resolveBacklinkRow]): a message that links the Artifact — its sender,
  /// what it says, where and how long ago — or a thread, named by the message
  /// that opened it, with the thread glyph and no sender and no time (those
  /// would say "this message links it", which a title does not).
  Widget _discussionRow(BuildContext context, BacklinkDiscussion discussion) {
    final t = RaftTokens.of(context);
    // Web's rows: where and when in the documents' caption, not the list
    // part's mono, which sets a relative time too wide beside them.
    final meta = t.scale(RaftTypeScale.caption, color: t.ui.foregroundHint);
    final row = resolveBacklinkRow(discussion);
    final open = widget.onOpenMessage;
    final target = row.target?.message;
    final press = open == null || target == null ? null : () => open(target);
    final where = artifactBacklinkWhere(discussion);
    final opening = row.opening?.message;
    if (opening == null) {
      return RaftListRow(
        key: ValueKey('artifact-backlinks-thread-${discussion.key}'),
        variant: RaftListRowVariant.entry,
        interactive: press != null,
        onPressed: press,
        children: [
          RaftIcon(RaftGlyph.thread, color: t.ui.foregroundHint),
          RaftListRowBody(
            children: [
              RaftListRowTitle(
                row.title.isEmpty ? raftText(context, 'Thread') : row.title,
              ),
              if (where.isNotEmpty) Text(where, style: meta),
            ],
          ),
        ],
      );
    }
    final author = opening.author;
    final name = author == null
        ? raftText(context, 'Someone')
        : artifactActorName(context, author);
    final initials = raftAvatarInitials(name, max: 1);
    final agent = author?.type == 'agent';
    final when = artifactRelativeTime(
      context,
      DateTime.tryParse(opening.createdAt),
    );
    return RaftListRow(
      key: ValueKey('artifact-backlinks-discussion-${discussion.key}'),
      variant: RaftListRowVariant.entry,
      interactive: press != null,
      onPressed: press,
      children: [
        ExcludeSemantics(
          child: RaftAvatar(
            name: name,
            uiSize: RaftAvatarSize.xs,
            imageUrl: author?.avatarUrl,
            content:
                !agent &&
                    (author?.avatarUrl?.isEmpty ?? true) &&
                    initials.isNotEmpty
                ? RaftAvatarInitials(initials, size: RaftAvatarSize.xs)
                : null,
            kind: agent ? RaftAvatarKind.agent : RaftAvatarKind.human,
          ),
        ),
        RaftListRowBody(
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: RaftSpace.x1_5,
              children: [
                Flexible(child: RaftListRowTitle(name)),
                if (opening.isOrigin)
                  RaftBadge(
                    key: const ValueKey('artifact-backlinks-origin-badge'),
                    label: raftText(context, 'Original message'),
                    appearance: RaftBadgeRecipeAppearance.soft,
                    variant: RaftBadgeRecipeVariant.muted,
                  ),
              ],
            ),
            RaftListRowDescription(
              opening.excerpt.isNotEmpty
                  ? opening.excerpt
                  : raftText(
                      context,
                      backlinkEmptyFallbackFile(opening)
                          ? 'Shared a file'
                          : 'Shared the link',
                    ),
            ),
            Text(
              [
                if (where.isNotEmpty) where,
                if (when.isNotEmpty) when,
              ].join(' · '),
              style: meta,
            ),
          ],
        ),
      ],
    );
  }
}
