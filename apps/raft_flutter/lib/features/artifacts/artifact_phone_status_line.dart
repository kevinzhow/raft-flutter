// The phone's comment status line (W45-11-10, Web v1.45
// ArtifactPhoneTalkBar.tsx `ArtifactPhoneStatusLine`): a solid row with a
// seam above it at the foot of the phone's Artifact page, where Web puts it
// over its talk bar (the page variant only, never in the comments sheet).
// Retry and drafts show only their button; the agent's sentences are one
// button that opens what they speak of.
import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../icu_message.dart';
import 'artifact_comment_composer.dart' show artifactCommentActorName;
import 'artifact_comment_store.dart';
import 'artifact_models.dart';
import 'artifact_phone_status.dart';
import 'artifact_review_store.dart';

class ArtifactPhoneStatusBar extends StatefulWidget {
  const ArtifactPhoneStatusBar({
    super.key,
    required this.store,
    required this.review,
    required this.data,
    required this.onShowComment,
    this.onOpenVersions,
  });

  final ArtifactCommentStore store;
  final ArtifactReviewStore? review;
  final ArtifactViewerData data;

  /// Open the comments, on the thread of this comment where there is one
  /// (Web `setActiveThreadId` then `setPanelOpen(true)`).
  final ValueChanged<String?> onShowComment;

  /// Web `onOpenVersions`: the versions, for a version with no reply to open.
  final VoidCallback? onOpenVersions;

  @override
  State<ArtifactPhoneStatusBar> createState() => _ArtifactPhoneStatusBarState();
}

class _ArtifactPhoneStatusBarState extends State<ArtifactPhoneStatusBar> {
  ArtifactAgentWorking? _working;

  /// The comments and the drafts the line is read from.
  late Listenable _changes = _listen();

  Listenable _listen() => Listenable.merge([widget.store, widget.review]);

  @override
  void initState() {
    super.initState();
    _watch();
  }

  @override
  void didUpdateWidget(covariant ArtifactPhoneStatusBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.store != widget.store || oldWidget.review != widget.review) {
      _changes = _listen();
    }
    // The watch is on the client that reads this Artifact: another one (a
    // new sign-in) watches again.
    if (oldWidget.data.card.id != widget.data.card.id ||
        oldWidget.data.card.author.type != widget.data.card.author.type ||
        oldWidget.store.workspace.client != widget.store.workspace.client) {
      _working?.dispose();
      _watch();
    }
  }

  /// Only an agent's Artifact has a working author to watch.
  void _watch() {
    final card = widget.data.card;
    _working = card.author.type == 'agent'
        ? (ArtifactAgentWorking(widget.store.workspace.client, card.id)
            ..addListener(_changed))
        : null;
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _working?.dispose();
    super.dispose();
  }

  ArtifactPhoneStatusLine? _line() {
    final store = widget.store;
    final review = widget.review;
    final data = widget.data;
    final news = artifactPhoneNews(
      store.comments,
      opening: store.openingIds,
      viewer: data.viewer,
      author: data.card.author,
    );
    final published = artifactPhonePublished(
      data,
      openedVersion: store.openedVersion,
      dismissedVersion: store.dismissedVersion,
      reply: news.agentReply,
    );
    final reply = news.agentReply;
    return resolveArtifactPhoneStatus(
      authorIsAgent: data.card.author.type == 'agent',
      draftsFailed: review?.failed ?? false,
      // Web ArtifactPhoneTalkBar.tsx:200-203: with no drafts left there is
      // nothing to send again, so no Try again to offer.
      draftsSendFailed:
          review != null &&
          review.problem.message != null &&
          review.drafts.isNotEmpty,
      agentWorking: _working?.active ?? false,
      agentPublished: published,
      agentReplied: published == null && reply != store.dismissedReply
          ? reply
          : null,
      draftCount: review?.drafts.length ?? 0,
      sentCommentId: news.sent,
    );
  }

  /// Web `openStatusTarget`.
  void _open(ArtifactPhoneStatusLine line) {
    final store = widget.store;
    final comment = line.commentId;
    switch (line.kind) {
      case ArtifactPhoneStatusKind.agentPublished:
        setState(() {
          store.dismissedVersion = line.version;
          if (comment != null) store.dismissedReply = comment;
        });
        if (comment != null) {
          widget.onShowComment(comment);
        } else {
          widget.onOpenVersions?.call();
        }
      case ArtifactPhoneStatusKind.agentReplied:
        setState(() => store.dismissedReply = comment);
        if (comment != null) widget.onShowComment(comment);
      // Web ArtifactPhoneTalkBar.tsx:329-333: the comments open even with no
      // comment of this opening to land on.
      case ArtifactPhoneStatusKind.agentWorking || ArtifactPhoneStatusKind.sent:
        widget.onShowComment(comment);
      case ArtifactPhoneStatusKind.draftsLoadFailed ||
          ArtifactPhoneStatusKind.draftsSendFailed ||
          ArtifactPhoneStatusKind.drafts:
        break;
    }
  }

  /// Web `sendDrafts`: the batch goes; drafts already gone are said once,
  /// and a refusal opens the comments, where the drafts can be fixed or
  /// deleted (Web ArtifactReviewContext.tsx:361-386 `openReview()`).
  Future<void> _send() async {
    final review = widget.review;
    if (review == null) return;
    final sent = await review.submit(widget.data.card.version);
    if (!mounted || !identical(review, widget.review)) return;
    if (sent.info case final info?) {
      showRaftToast(context, info, tone: RaftToastRecipeTone.info);
    } else if (sent == ArtifactReviewSubmitted.refused) {
      widget.onShowComment(null);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _changes,
    builder: (context, _) => _build(context),
  );

  Widget _build(BuildContext context) {
    final line = _line();
    if (line == null) return const SizedBox.shrink();
    final t = RaftTokens.of(context);
    final review = widget.review;
    final footnote = t.scale(RaftTypeScale.footnote);
    Widget frame(Widget child) => DecoratedBox(
      key: const ValueKey('artifact-phone-status-line'),
      decoration: BoxDecoration(
        color: t.ui.layerCard,
        border: Border(top: BorderSide(color: t.ui.lineSeam)),
      ),
      // The page's last row here: no talk bar below it takes the inset.
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          // Web `min-h-9` (36px).
          constraints: const BoxConstraints(minHeight: RaftMetrics.buttonLg),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: RaftSpace.x3,
              vertical: RaftSpace.x1,
            ),
            child: child,
          ),
        ),
      ),
    );
    Widget action(
      String label,
      VoidCallback? onPressed, {
      required RaftButtonRecipeVariant tone,
    }) => Flexible(
      // Web `shrink-0` beside the words' `flex-1`: with large text the words
      // keep half the row and the button's own label ellipsizes.
      child: Align(
        alignment: AlignmentDirectional.centerEnd,
        child: RaftButton(
          key: const ValueKey('artifact-phone-status-action'),
          label: raftText(context, label),
          tone: tone,
          size: RaftButtonRecipeSize.sm,
          onPressed: onPressed,
        ),
      ),
    );
    final busy = review?.busy ?? true;
    switch (line.kind) {
      case ArtifactPhoneStatusKind.draftsLoadFailed ||
          ArtifactPhoneStatusKind.draftsSendFailed:
        final load = line.kind == ArtifactPhoneStatusKind.draftsLoadFailed;
        return Semantics(
          liveRegion: true,
          child: frame(
            Row(
              spacing: RaftSpace.x2,
              children: [
                Expanded(
                  child: Text(
                    raftText(
                      context,
                      load ? "Couldn't load drafts" : "Couldn't send drafts",
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: footnote.copyWith(color: t.ui.dangerStrong),
                  ),
                ),
                action(
                  'Try again',
                  load
                      ? () => review?.load()
                      : busy
                      ? null
                      : _send,
                  tone: RaftButtonRecipeVariant.ghost,
                ),
              ],
            ),
          ),
        );
      case ArtifactPhoneStatusKind.drafts:
        return Semantics(
          liveRegion: true,
          child: frame(
            Row(
              spacing: RaftSpace.x2,
              children: [
                Expanded(
                  child: Text(
                    icuText(
                      context,
                      '{count, plural, one {# unsent draft} other {# unsent drafts}}',
                      {'count': line.count},
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: footnote.copyWith(color: t.ui.foregroundMuted),
                  ),
                ),
                action(
                  'Send',
                  busy ? null : _send,
                  tone: RaftButtonRecipeVariant.outline,
                ),
              ],
            ),
          ),
        );
      case ArtifactPhoneStatusKind.agentWorking ||
          ArtifactPhoneStatusKind.agentPublished ||
          ArtifactPhoneStatusKind.agentReplied ||
          ArtifactPhoneStatusKind.sent:
        return _agentLine(context, line, frame);
    }
  }

  Widget _agentLine(
    BuildContext context,
    ArtifactPhoneStatusLine line,
    Widget Function(Widget) frame,
  ) {
    final t = RaftTokens.of(context);
    final author = widget.data.card.author;
    final name = artifactCommentActorName(context, author);
    final (String title, String? detail) = switch (line.kind) {
      ArtifactPhoneStatusKind.agentWorking => (
        raftFormat(context, '{name} is working on it', {'name': name}),
        line.commentId == null ? null : raftText(context, 'Got your comment'),
      ),
      ArtifactPhoneStatusKind.agentPublished => (
        raftFormat(context, '{name} published v{version}', {
          'name': name,
          'version': '${line.version}',
        }),
        line.note,
      ),
      ArtifactPhoneStatusKind.agentReplied => (
        raftFormat(context, '{name} replied', {'name': name}),
        null,
      ),
      _ => (raftFormat(context, 'Sent to {name}', {'name': name}), null),
    };
    final footnote = t.scale(RaftTypeScale.footnote);
    final muted = footnote.copyWith(color: t.ui.foregroundMuted);
    return RaftInteractive(
      semanticLabel: detail == null ? title : '$title · $detail',
      onPressed: () => _open(line),
      builder: (context, state) => frame(
        Row(
          spacing: RaftSpace.x2,
          children: [
            ExcludeSemantics(
              child: RaftAvatar(
                name: name,
                uiSize: RaftAvatarSize.xs,
                imageUrl: author.avatarUrl,
                kind: RaftAvatarKind.agent,
                presence: line.kind == ArtifactPhoneStatusKind.agentWorking
                    ? const RaftAvatarPresence(
                        activity: RaftAvatarActivity.working,
                      )
                    : null,
              ),
            ),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: title,
                      style: t.scale(
                        RaftTypeScale.footnote,
                        weight: FontWeight.w600,
                      ),
                    ),
                    if (detail != null) ...[
                      TextSpan(text: ' · ', style: muted),
                      TextSpan(text: detail, style: muted),
                    ],
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            RaftIcon(
              RaftGlyph.chevronRight,
              size: 16,
              color: t.ui.foregroundMuted,
            ),
          ],
        ),
      ),
    );
  }
}
