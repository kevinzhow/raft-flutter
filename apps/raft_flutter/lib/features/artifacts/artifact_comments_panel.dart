import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show RenderAbstractViewport, RenderSliverMultiBoxAdaptor;
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_ui/recipes.dart' show RaftInputGroupRecipeSize;

import '../icu_message.dart';
import 'artifact_comment_anchor.dart';
import 'artifact_comment_composer.dart';
import 'artifact_comment_models.dart';
import 'artifact_comment_reading.dart';
import 'artifact_comment_search.dart';
import 'artifact_comment_store.dart';
import 'artifact_models.dart';
import 'artifact_review_store.dart';
import 'artifact_text.dart' show artifactRelativeTime;

class ArtifactCommentsPanel extends StatefulWidget {
  const ArtifactCommentsPanel({
    super.key,
    required this.store,
    required this.data,
    required this.onClose,
    this.initialComment,
    this.conversationId,
    this.active,
    this.filePath,
    this.review,
    this.insert,
    this.clock,
    this.onReviewComposerChanged,
    this.onShowInPage,
    this.landingKey = 0,
  });

  final ArtifactCommentStore store;
  final ArtifactViewerData data;
  final VoidCallback onClose;
  final String? initialComment, filePath, conversationId;
  final bool Function()? active;
  final ArtifactReviewStore? review;
  final ArtifactCommentInsert? insert;
  final DateTime Function()? clock;
  final void Function(Object, ArtifactReviewComposerState?)?
  onReviewComposerChanged;

  /// A thread the reader chose here: the framed page scrolls to its mark and draws
  /// it active (#406, Web `focusedMark`). A thread with no mark there is reported
  /// too; the page is simply not asked for it.
  final ValueChanged<String>? onShowInPage;

  /// Rises each time the list is pointed at [initialComment], so the same comment
  /// asked for again lands again: a mark tapped in the page a second time, after
  /// the reader chose another card here (#406, Web `frameActivations`).
  final int landingKey;

  @override
  State<ArtifactCommentsPanel> createState() => _ArtifactCommentsPanelState();
}

class _ArtifactCommentsPanelState extends State<ArtifactCommentsPanel> {
  final _scroll = ScrollController();
  final _landing = GlobalKey();
  final _resolvedDisclosure = GlobalKey();
  String? _activeThread;
  bool _resolvedOpen = false, _landed = false;

  /// The thread the list lands on, and the place of its card among the list's
  /// children as the last build made them (null: not among them). The list
  /// lays out only the children near its viewport, so that place, against the
  /// children it laid out, says which way a card far away is (#406).
  String? _landingThread;
  int? _landingChild;

  /// Scroll offsets where the landing found its card further down
  /// ([_landingAbove]) or further up ([_landingBelow]): it is between them.
  double? _landingAbove, _landingBelow;

  /// Which landing a frame's step belongs to: a newer landing, or the reader
  /// choosing a card, ends the one before it, whose steps still queued for the
  /// frame would read the list where the newer one has just moved it.
  int _landingGeneration = 0;

  ArtifactComment? _reply, _edit;
  ArtifactReviewDraft? _editDraft;

  /// The list's search (Web `useArtifactCommentSearch`). What the reader
  /// changes while searching (the Resolved section folded) goes when the
  /// words change; the list's own state is never touched by it.
  final _search = TextEditingController();
  List<String> _terms = const [];
  bool? _searchResolvedOpen;

  /// Where the list was scrolled as the search began, given back when it
  /// ends.
  double? _scrolledAt;

  /// Where the reader had read to as this opening of the list began (Web's
  /// list session `mark`): held while it stays open, so what comes in since
  /// is new too. Taken once the comments first loaded.
  ArtifactCommentReadMark? _mark;
  ArtifactCommentReadMark? get _readMark => _mark ??= store.readMark;

  ArtifactCommentStore get store => widget.store;

  ScrollController get _discussionScroll =>
      (widget.insert == null
          ? null
          : RaftSheetScope.maybeOf(context)?.scrollController) ??
      _scroll;
  bool get _canComment => widget.data.capabilities.comment;
  bool get _regularSheet =>
      widget.insert == null && RaftSheetScope.maybeOf(context) != null;

  /// Web `searchOffered`: the comments are read and there are some, or
  /// words are already in the field.
  bool _searchOffered(List<ArtifactCommentThread> threads) =>
      store.current &&
      store.loaded &&
      !store.failed &&
      (threads.isNotEmpty || _search.text.isNotEmpty);

  ArtifactCommentSearchResult? _searchFound(
    List<ArtifactCommentThread> threads,
  ) => _terms.isEmpty
      ? null
      : searchCommentThreads(
          threads,
          _terms,
          name: (actor) => artifactCommentActorName(context, actor),
          mention: (actor) => artifactCommentMentionLabel(context, actor),
        );

  bool _own(ArtifactComment comment) =>
      comment.author.type == 'user' &&
      comment.author.id == store.workspace.client.user?.id;
  bool _canResolve(ArtifactComment comment) =>
      _canComment && (_own(comment) || widget.data.capabilities.delete);

  @override
  void initState() {
    super.initState();
    store.addListener(_storeChanged);
    _storeChanged();
  }

  @override
  void didUpdateWidget(covariant ArtifactCommentsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filePath != widget.filePath ||
        oldWidget.data.card.version != widget.data.card.version ||
        widget.insert != null && oldWidget.insert != widget.insert) {
      _activeThread = null;
      _reply = null;
      _edit = null;
      _editDraft = null;
    }
    // The list was pointed at a comment again while it stayed open (a mark tapped in
    // the page, #406; the phone status line): it lands on that one now, the same one
    // too.
    if (widget.initialComment != null &&
        (widget.initialComment != oldWidget.initialComment ||
            widget.landingKey != oldWidget.landingKey)) {
      _landed = false;
      _activeThread = null;
      _storeChanged();
    }
  }

  void _storeChanged() {
    if (_landed || widget.initialComment == null) return;
    for (final thread in store.threads) {
      if (thread.id != widget.initialComment &&
          !thread.replies.any((reply) => reply.id == widget.initialComment)) {
        continue;
      }
      _landed = true;
      _landingThread = thread.id;
      _landingChild = null;
      _landingAbove = null;
      _landingBelow = null;
      _resolvedOpen = thread.resolved;
      _showInSearch(thread);
      _landOn(_landingTries, ++_landingGeneration);
      break;
    }
  }

  /// A landing on a thread the search does not show ends the search, so the list
  /// shows it; one it shows in its folded Resolved section opens that (Web
  /// `ArtifactCommentsPanel.tsx:238-247`). Where the list goes is the landing's
  /// to say, not where it was before the search.
  void _showInSearch(ArtifactCommentThread thread) {
    if (_terms.isEmpty) return;
    if (_searchFound(store.threads)?.threads.contains(thread.id) != true) {
      _scrolledAt = null;
      _clearSearch();
    } else if (thread.resolved) {
      _searchResolvedOpen = true;
    }
  }

  /// How many frames a landing may spend moving the list toward its thread.
  /// Each one halves the stretch of the list the card can be in, so this
  /// reaches a card thousands of screens down.
  static const _landingTries = 24;

  /// Brings the landing thread into view once the list has built its card.
  /// A card far from the viewport has no context to scroll to yet, so move
  /// the list toward it ([_stepTowardLanding]), let the list build there, and
  /// look again on the next frame. Web has every card in the DOM and only
  /// scrolls (`packages/web/src/apps/artifacts/ArtifactCommentsPanel.tsx:181`,
  /// `scrollIntoView({block: "nearest"})`).
  void _landOn(int tries, int generation) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || generation != _landingGeneration) return;
      if (_landing.currentContext case final target?) {
        unawaited(Scrollable.ensureVisible(target));
      } else if (tries > 0 && _stepTowardLanding()) {
        _landOn(tries - 1, generation);
      }
    });
  }

  /// Moves the list toward the landing card by what it laid out where it
  /// stands: when every child it laid out comes before the card (the reader's
  /// drafts, the cards above), the card is further down; when every one comes
  /// after it, further up. The list goes halfway between the nearest places
  /// already known to be above and below the card (its ends while there are
  /// none), so it closes in on the card whatever the heights of the cards and
  /// drafts on the way. False when there is nowhere to go: no card to land
  /// on, no list laid out, or no room left between the two places.
  bool _stepTowardLanding() {
    final scroll = _discussionScroll;
    final child = _landingChild;
    // One list on the controller: the sheet's handle may share it.
    if (child == null || scroll.positions.length != 1) return false;
    final position = scroll.position;
    final laidOut = _laidOutChildren(position);
    if (laidOut == null || !position.hasContentDimensions) return false;
    final at = position.pixels;
    if (child > laidOut.last) {
      _landingAbove = at;
      if ((_landingBelow ?? double.infinity) <= at) _landingBelow = null;
    } else if (child < laidOut.first) {
      _landingBelow = at;
      if ((_landingAbove ?? double.negativeInfinity) >= at) {
        _landingAbove = null;
      }
    } else {
      return false;
    }
    final from = _landingAbove ?? position.minScrollExtent;
    final to = _landingBelow ?? position.maxScrollExtent;
    final next = ((from + to) / 2).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((next - at).abs() < 1) return false;
    position.jumpTo(next);
    return true;
  }

  /// The places among the list's children of the first and last child it
  /// laid out around its viewport (cards kept alive out of view are not
  /// among them); null when no list is laid out.
  static ({int first, int last})? _laidOutChildren(ScrollPosition position) {
    RenderSliverMultiBoxAdaptor? list;
    void visit(RenderObject child) {
      if (list != null) return;
      if (child is RenderSliverMultiBoxAdaptor) {
        list = child;
      } else {
        child.visitChildren(visit);
      }
    }

    position.context.storageContext.findRenderObject()?.visitChildren(visit);
    final first = list?.firstChild, last = list?.lastChild;
    if (first == null || last == null) return null;
    return (first: list!.indexOf(first), last: list!.indexOf(last));
  }

  @override
  void dispose() {
    store.removeListener(_storeChanged);
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  void _searchFor(String query) {
    final terms = commentSearchTerms(query);
    if (terms.join(' ') == _terms.join(' ')) {
      // Words that were no words ("   ", "@@") cleared: the field's own
      // text still decides whether the search is offered.
      if (query.isEmpty) setState(() {});
      return;
    }
    final scroll = _discussionScroll;
    final began = _terms.isEmpty;
    if (began && scroll.hasClients) _scrolledAt = scroll.offset;
    setState(() {
      _terms = terms;
      _searchResolvedOpen = null;
    });
    // Each new search shows its results from the top; the end of one gives
    // the list back where it was.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !scroll.hasClients) return;
      final position = scroll.position;
      if (_terms.isNotEmpty) {
        position.jumpTo(position.minScrollExtent);
      } else if (_scrolledAt case final offset?) {
        _scrolledAt = null;
        position.jumpTo(
          offset.clamp(position.minScrollExtent, position.maxScrollExtent),
        );
      }
    });
  }

  void _clearSearch() {
    _search.clear();
    _searchFor('');
  }

  /// [sent]: the comment posted or edited. Where the search doesn't show its
  /// thread, the search ends, so the list shows it (Web: a thread picked
  /// that the search doesn't show ends the search).
  void _done(ArtifactComment? sent) {
    if (sent != null && _terms.isNotEmpty) {
      final threads = store.threads;
      final thread = threads
          .where(
            (thread) =>
                thread.id == sent.id ||
                thread.root?.id == sent.id ||
                thread.replies.any((reply) => reply.id == sent.id),
          )
          .firstOrNull;
      if (thread == null ||
          _searchFound(threads)?.threads.contains(thread.id) != true) {
        _clearSearch();
      }
    }
    setState(() {
      _reply = null;
      _edit = null;
      _editDraft = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final scroll = _discussionScroll;
      if (scroll.hasClients) {
        scroll.jumpTo(scroll.position.maxScrollExtent);
      }
    });
  }

  Future<void> _delete(ArtifactComment comment) async {
    final yes = await RaftConfirmDialog.show(
      context,
      RaftConfirmDialog(
        title: raftText(context, 'Delete this comment?'),
        message: raftText(context, 'The comment is deleted for everyone.'),
        confirmLabel: raftText(context, 'Delete comment'),
        surfaceKey: const ValueKey('artifact-comment-delete-dialog'),
      ),
    );
    if (!mounted || yes != true) return;
    try {
      await store.delete(comment.id);
    } catch (_) {
      if (mounted) {
        showRaftToast(
          context,
          raftText(context, "Couldn't delete the comment. Try again."),
        );
      }
    }
  }

  Future<void> _resolve(ArtifactComment root) async {
    try {
      await store.changeThread(root, root.resolvedAt == null);
    } catch (_) {
      if (mounted) {
        showRaftToast(
          context,
          raftText(context, "Couldn't update the comment. Try again."),
        );
      }
    }
  }

  /// [marks]: the words searched for, where this comment matches them.
  Widget _entry(ArtifactComment comment, {List<String> marks = const []}) {
    final t = RaftTokens.of(context);
    if (comment.deleted) {
      return Text(
        raftText(context, 'Comment deleted'),
        style: t
            .scale(RaftTypeScale.callout, color: t.ui.foregroundHint)
            .copyWith(fontStyle: FontStyle.italic),
      );
    }
    final name = artifactCommentActorName(context, comment.author);
    final time = artifactRelativeTime(
      context,
      DateTime.tryParse(comment.createdAt),
      now: widget.clock?.call(),
    );
    final agent = comment.author.type == 'agent';
    final avatarUrl = comment.author.avatarUrl;
    final initials = raftAvatarInitials(name, max: 1);
    final editing = _edit?.id == comment.id;
    final showActions = _canComment && _own(comment);
    final scaled = RaftScaled.grows(context);
    final authorStyle = t.scale(RaftTypeScale.subhead, weight: FontWeight.w700);
    final author = Text.rich(
      TextSpan(children: commentSearchSpans(context, name, marks, authorStyle)),
      style: authorStyle,
      maxLines: scaled ? null : 1,
      overflow: scaled ? null : TextOverflow.ellipsis,
    );
    const headerGap = RaftSpace.x1_5;
    final details = Wrap(
      spacing: headerGap,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (scaled) author,
        if (agent)
          RaftBadge(
            label: raftText(context, 'Agent'),
            appearance: RaftBadgeRecipeAppearance.outline,
          ),
        if (time.isNotEmpty)
          Text(
            time,
            style: t.scale(
              RaftTypeScale.monoMeta,
              mono: true,
              color: t.ui.foregroundHint,
            ),
          ),
        if (comment.edited)
          Text(
            raftText(context, 'edited'),
            style: t.scale(RaftTypeScale.caption, color: t.ui.foregroundHint),
          ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RaftSpace.x1,
      children: [
        Row(
          spacing: headerGap,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(end: RaftSpace.half),
              child: ExcludeSemantics(
                child: RaftAvatar(
                  name: name,
                  uiSize: RaftAvatarSize.xs,
                  imageUrl: avatarUrl,
                  content:
                      !agent &&
                          (avatarUrl?.isEmpty ?? true) &&
                          initials.isNotEmpty
                      ? RaftAvatarInitials(initials, size: RaftAvatarSize.xs)
                      : null,
                  kind: agent ? RaftAvatarKind.agent : RaftAvatarKind.human,
                ),
              ),
            ),
            Expanded(
              child: scaled
                  ? details
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final minimumAuthorWidth = authorStyle.fontSize ?? 0;
                        final detailsWidth =
                            (constraints.maxWidth -
                                    headerGap -
                                    minimumAuthorWidth)
                                .clamp(0, double.infinity)
                                .toDouble();
                        return Row(
                          spacing: headerGap,
                          children: [
                            Flexible(child: author),
                            if (details.children.isNotEmpty)
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: detailsWidth,
                                ),
                                child: details,
                              ),
                          ],
                        );
                      },
                    ),
            ),
            if (showActions) _commentActions(comment, name),
          ],
        ),
        if (!editing)
          ArtifactCommentBody(
            body: comment.body,
            viewer: widget.data.viewer,
            marks: marks,
          ),
        if (comment.images.isNotEmpty)
          Wrap(
            spacing: RaftSpace.x1,
            runSpacing: RaftSpace.x1,
            children: [
              for (final id in comment.images)
                _ArtifactCommentImage(key: ValueKey(id), store: store, id: id),
            ],
          ),
        if (editing) _composer(edit: comment),
      ],
    );
  }

  Widget _cardMeta(String label, {RaftGlyph? glyph}) {
    final t = RaftTokens.of(context);
    final color = t.ui.foregroundHint;
    return Row(
      spacing: RaftSpace.x1,
      children: [
        if (glyph != null) RaftIcon(glyph, size: 14, color: color),
        Flexible(
          child: Text(
            label,
            style: t.scale(RaftTypeScale.caption, color: color),
          ),
        ),
      ],
    );
  }

  Widget _commentActions(ArtifactComment comment, String name) {
    final label = raftFormat(context, "More actions for {name}'s comment", {
      'name': name,
    });
    return RaftDropdownMenu(
      label: label,
      kind: RaftMenuKind.dropdownMenu,
      align: RaftDropdownAlign.end,
      entries: [
        RaftMenuEntry(
          label: raftText(context, 'Edit'),
          glyph: RaftGlyph.pencil,
          onPressed: () => setState(() {
            _reply = null;
            _editDraft = null;
            _edit = comment;
          }),
        ),
        RaftMenuEntry(
          label: raftText(context, 'Delete'),
          glyph: RaftGlyph.trash2,
          onPressed: () => unawaited(_delete(comment)),
        ),
      ],
      triggerBuilder: (context, focus, pressed) => RaftButton(
        key: ValueKey('artifact-comment-more-${comment.id}'),
        glyph: RaftGlyph.ellipsisVertical,
        tone: RaftButtonRecipeVariant.ghost,
        tooltip: label,
        semanticLabel: label,
        focusNode: focus,
        size: RaftButtonRecipeSize.iconSm,
        onPressed: pressed,
      ),
    );
  }

  void _revealNearestEdge(BuildContext targetContext) {
    if (!targetContext.mounted) return;
    final position = Scrollable.maybeOf(targetContext)?.position;
    final target = targetContext.findRenderObject();
    if (position == null ||
        !_scroll.positions.contains(position) ||
        !position.hasContentDimensions ||
        position.isScrollingNotifier.value ||
        target == null ||
        !target.attached) {
      return;
    }
    final viewport = RenderAbstractViewport.maybeOf(target);
    if (viewport == null) return;

    final start = viewport.getOffsetToReveal(target, 0).offset;
    final end = viewport.getOffsetToReveal(target, 1).offset;
    // Keep the reading position when both edges of a tall target are clipped.
    final offset = position.pixels
        .clamp(math.min(start, end), math.max(start, end))
        .clamp(position.minScrollExtent, position.maxScrollExtent);
    if (offset != position.pixels) position.jumpTo(offset.toDouble());
  }

  void _activateThread(String id, BuildContext cardContext) {
    // The page is asked again for the thread already chosen too: the reader may
    // have scrolled the page away from it since (#406).
    widget.onShowInPage?.call(id);
    _landingGeneration++;
    if (_activeThread == id) return;
    setState(() => _activeThread = id);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _activeThread != id) return;
      _revealNearestEdge(cardContext);
    });
  }

  void _toggleResolved() {
    if (_terms.isNotEmpty) {
      setState(() => _searchResolvedOpen = !(_searchResolvedOpen ?? true));
      return;
    }
    setState(() => _resolvedOpen = !_resolvedOpen);
    if (!_resolvedOpen || !_regularSheet) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_resolvedOpen || !_regularSheet) return;
      if (_resolvedDisclosure.currentContext case final disclosure?) {
        _revealNearestEdge(disclosure);
      }
    });
  }

  Widget _thread(
    BuildContext cardContext,
    ArtifactCommentThread thread,
    ArtifactCommentSearchResult? found,
  ) {
    List<String> marks(ArtifactComment comment) =>
        found?.comments.contains(comment.id) == true ? _terms : const [];
    final t = RaftTokens.of(context);
    final root = thread.root;
    final landing =
        thread.id == widget.initialComment ||
        thread.replies.any((reply) => reply.id == widget.initialComment);
    final resolutionLabel = raftText(
      context,
      thread.resolved ? 'Reopen' : 'Resolve',
    );
    final comments = [?root, ...thread.replies];
    final fresh = comments
        .where(
          (comment) =>
              artifactCommentIsNew(comment, _readMark, widget.data.viewer),
        )
        .length;
    final firstNew = fresh == 0
        ? null
        : comments.indexWhere(
            (comment) =>
                artifactCommentIsNew(comment, _readMark, widget.data.viewer),
          );
    Widget divider() => Padding(
      padding: const EdgeInsets.only(top: RaftSpace.x1),
      child: RaftCommentNewDivider(
        key: const ValueKey('artifact-comment-new-divider'),
        label: artifactCommentNewLabel(
          context,
          fresh,
          wholeThread: firstNew == 0,
        ),
      ),
    );
    return RaftCommentCard(
      key: landing ? _landing : ValueKey(thread.id),
      active: _activeThread == null ? landing : _activeThread == thread.id,
      onActivate: () => _activateThread(thread.id, cardContext),
      children: [
        if (ArtifactCommentWhere.of(
              context,
              thread.first,
              found: artifactAnchorFound(
                thread.first,
                version: widget.data.card.version,
                units: store.shellUnits,
                frameLost: store.frameLost,
              ),
            )
            case final where?)
          ArtifactCommentWhereLine(
            where,
            key: ValueKey(
              thread.first.anchor == null
                  ? 'artifact-comment-where'
                  : 'artifact-comment-anchor',
            ),
          ),
        if (root == null)
          Text(
            raftText(context, 'Reply to an earlier comment'),
            style: t
                .scale(RaftTypeScale.callout, color: t.ui.foregroundHint)
                .copyWith(fontStyle: FontStyle.italic),
          )
        else ...[
          if (firstNew == 0) divider(),
          _entry(root, marks: marks(root)),
        ],
        for (final (index, reply) in thread.replies.indexed) ...[
          if (firstNew == index + (root == null ? 0 : 1)) divider(),
          Padding(
            padding: const EdgeInsets.only(top: RaftSpace.x1),
            child: _entry(reply, marks: marks(reply)),
          ),
        ],
        if ((root?.resolvedBy, root?.resolvedAt) case (
          final resolver?,
          final resolvedAt?,
        ))
          _cardMeta(
            raftFormat(context, 'Resolved by {name} · {time}', {
              'name': artifactCommentActorName(context, resolver),
              'time': artifactRelativeTime(
                context,
                DateTime.tryParse(resolvedAt),
                now: widget.clock?.call(),
              ),
            }),
            glyph: RaftGlyph.squareCheckBig,
          ),
        if (_reply?.id == root?.id && root != null)
          _composer(reply: root)
        else if (root != null && _canComment)
          Wrap(
            spacing: RaftSpace.x1,
            children: [
              if (!root.deleted)
                RaftButton(
                  label: raftText(context, 'Reply'),
                  glyph: RaftGlyph.reply,
                  tone: RaftButtonRecipeVariant.ghost,
                  size: RaftButtonRecipeSize.md,
                  onPressed: () => setState(() {
                    _edit = null;
                    _editDraft = null;
                    _reply = root;
                  }),
                ),
              if (_canResolve(root))
                RaftButton(
                  label: resolutionLabel,
                  glyph: thread.resolved
                      ? RaftGlyph.reopenTask
                      : RaftGlyph.squareCheckBig,
                  tone: RaftButtonRecipeVariant.ghost,
                  size: RaftButtonRecipeSize.md,
                  busy: store.changing(root.id),
                  loadingLabel: resolutionLabel,
                  onPressed: () => unawaited(_resolve(root)),
                ),
            ],
          ),
      ],
    );
  }

  Widget _composer({
    ArtifactComment? reply,
    ArtifactComment? edit,
    ArtifactReviewDraft? draft,
  }) {
    final place =
        draft?.place ??
        edit?.place ??
        reply?.place ??
        ArtifactCommentPlace(widget.filePath);
    final footer = reply == null && edit == null && draft == null;
    return ArtifactCommentComposer(
      key: ValueKey((
        widget.data.card.version,
        place.path,
        reply?.id,
        edit?.id,
        draft?.id,
      )),
      store: store,
      conversationId: widget.conversationId,
      active: () => mounted && _canComment && (widget.active?.call() ?? true),
      place: place,
      version: draft?.version ?? widget.data.card.version,
      reply: reply,
      edit: edit,
      review: widget.review,
      draft: draft,
      autofocus: !footer,
      standing: footer && widget.insert == null,
      insert: footer ? widget.insert : null,
      onReviewComposerChanged: widget.onReviewComposerChanged,
      onCancel: footer
          ? null
          : () {
              setState(() {
                _reply = null;
                _edit = null;
                _editDraft = null;
              });
            },
      onDone: _done,
    );
  }

  Widget _groupHeading(String label) {
    final t = RaftTokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: RaftSpace.x1),
      child: Text(
        label,
        style: t.scale(
          RaftTypeScale.footnote,
          weight: FontWeight.w700,
          color: t.ui.foregroundHint,
        ),
      ),
    );
  }

  /// The threads by file in the order the list shows them (Web `groupThreads`):
  /// the whole Artifact first, then each file in the version's order, files no
  /// longer in it after them as they come; each file's in page order.
  List<({String? path, List<ArtifactCommentThread> threads})> _fileGroups(
    List<ArtifactCommentThread> threads,
  ) {
    final groups = <String?, List<ArtifactCommentThread>>{null: []};
    for (final thread in threads) {
      (groups[thread.first.place.path] ??= []).add(thread);
    }
    final order = {
      for (final (index, file) in widget.data.files.indexed) file.path: index,
    };
    int rank(String? path) => path == null ? -1 : order[path] ?? order.length;
    final populatedGroups =
        [
          for (final (index, group) in groups.entries.indexed)
            if (group.value.isNotEmpty) (index: index, group: group),
        ]..sort(
          (a, b) => switch (rank(a.group.key).compareTo(rank(b.group.key))) {
            0 => a.index.compareTo(b.index),
            final byFile => byFile,
          },
        );
    return [
      for (final (group: group, index: _) in populatedGroups)
        (path: group.key, threads: _inPageOrder(group.value)),
    ];
  }

  Iterable<Widget> _groups(
    List<ArtifactCommentThread> threads,
    ArtifactCommentSearchResult? found,
  ) sync* {
    final regularSheet = _regularSheet;
    for (final (index, group) in _fileGroups(threads).indexed) {
      if (regularSheet && index > 0) yield const SizedBox(height: RaftSpace.x4);
      final heading = _groupHeading(
        group.path ?? raftText(context, 'Whole Artifact'),
      );
      yield regularSheet
          ? heading
          : Padding(
              padding: const EdgeInsets.only(bottom: RaftSpace.x2),
              child: heading,
            );
      for (final thread in group.threads) {
        yield Padding(
          key: ValueKey(('artifact-comment-thread', thread.id)),
          padding: regularSheet
              ? const EdgeInsets.only(top: RaftSpace.x2)
              : const EdgeInsets.only(bottom: RaftSpace.x2),
          child: Builder(builder: (context) => _thread(context, thread, found)),
        );
      }
    }
  }

  /// A file's threads in the order of the page (Web `sortThreads` Page
  /// order); each tie oldest first, as the threads come.
  static List<ArtifactCommentThread> _inPageOrder(
    List<ArtifactCommentThread> threads,
  ) => [
    for (final (:thread, place: _, index: _)
        in [
          for (final (index, thread) in threads.indexed)
            (
              place: artifactPlaceInFile(thread.first),
              index: index,
              thread: thread,
            ),
        ]..sort((a, b) {
          final ((ta, pa), (tb, pb)) = (a.place, b.place);
          return switch ((ta.compareTo(tb), pa.compareTo(pb))) {
            (0, 0) => a.index.compareTo(b.index),
            (0, final byPlace) => byPlace,
            (final byTier, _) => byTier,
          };
        }))
      thread,
  ];

  List<Widget> _drafts(ArtifactReviewStore review) {
    final t = RaftTokens.of(context);
    return [
      if (review.failed)
        RaftButton(
          label: raftText(context, "Drafts didn't load · Retry"),
          onPressed: review.load,
        ),
      if (review.problem.message case final problem?)
        Semantics(
          liveRegion: true,
          child: Text(
            raftText(context, problem),
            style: t.scale(
              RaftTypeScale.footnote,
              color: t.semantic.dangerStrong,
            ),
          ),
        ),
      if (review.drafts.isNotEmpty) ...[
        _groupHeading(raftText(context, 'Your drafts')),
        for (final draft in review.drafts)
          Padding(
            padding: const EdgeInsets.only(top: RaftSpace.x2),
            child: RaftCommentCard(
              key: ValueKey(draft.id),
              privateDraft: true,
              // Web DraftCard: the refused draft is marked and says why.
              active: review.rejected?.draftId == draft.id,
              children: [
                _cardMeta(
                  draft.place.path ?? raftText(context, 'Whole Artifact'),
                ),
                if (_editDraft?.id == draft.id)
                  _composer(draft: draft)
                else
                  ArtifactCommentBody(
                    body: draft.body,
                    viewer: widget.data.viewer,
                    // DraftCard uses Text.Sans body in both viewport tiers.
                    style: RaftTypography.sans(t, color: t.ui.foreground)
                        .copyWith(
                          leadingDistribution:
                              raftCssTextHeightBehavior.leadingDistribution,
                        ),
                  ),
                for (final id in draft.images)
                  _ArtifactCommentImage(
                    key: ValueKey(id),
                    store: store,
                    id: id,
                  ),
                if (review.rejected case final refusal?
                    when refusal.draftId == draft.id)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      key: ValueKey('artifact-review-draft-reason-${draft.id}'),
                      raftText(context, refusal.reason),
                      style: t.scale(
                        RaftTypeScale.footnote,
                        color: t.semantic.dangerStrong,
                      ),
                    ),
                  ),
                if (_editDraft?.id != draft.id)
                  Wrap(
                    spacing: RaftSpace.x1,
                    children: [
                      RaftButton(
                        label: raftText(context, 'Edit'),
                        glyph: RaftGlyph.pencil,
                        tone: RaftButtonRecipeVariant.ghost,
                        onPressed: review.busy
                            ? null
                            : () => setState(() {
                                _reply = null;
                                _edit = null;
                                _editDraft = draft;
                              }),
                      ),
                      // Web DraftCard's Send (#421): this draft on its own.
                      RaftButton(
                        key: ValueKey('artifact-review-draft-send-${draft.id}'),
                        label: raftText(context, 'Send'),
                        semanticLabel: raftFormat(
                          context,
                          'Send draft: {excerpt}',
                          {'excerpt': _draftExcerpt(context, draft)},
                        ),
                        tone: RaftButtonRecipeVariant.outline,
                        onPressed: review.busy
                            ? null
                            : () => unawaited(review.sendOne(draft.id)),
                      ),
                      RaftButton(
                        label: raftText(context, 'Delete'),
                        glyph: RaftGlyph.trash2,
                        tone: RaftButtonRecipeVariant.ghost,
                        onPressed: review.busy
                            ? null
                            : () => _discard(review, draft.id),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        if (widget.insert != null || store.reviewId != null)
          Wrap(
            alignment: WrapAlignment.end,
            spacing: RaftSpace.x2,
            children: [
              RaftButton(
                label: raftText(context, 'Discard all'),
                tone: RaftButtonRecipeVariant.ghost,
                onPressed: review.busy ? null : () => _discard(review, null),
              ),
              RaftButton(
                key: const ValueKey('artifact-review-submit'),
                label: raftFormat(context, 'Send {count}', {
                  'count': review.drafts.length,
                }),
                onPressed: review.busy || _editDraft != null
                    ? null
                    : () => unawaited(_submit(review)),
              ),
            ],
          )
        else
          const SizedBox(height: RaftSpace.x4),
      ],
    ];
  }

  static final _whitespaceRun = RegExp(r'\s+');

  /// Web `draftExcerpt`: the start of a draft's own words, so the Edit, Send
  /// and Delete of a list of drafts can be told apart by their names.
  String _draftExcerpt(BuildContext context, ArtifactReviewDraft draft) {
    // Web `shortQuote` over `draftFromBody`, at EXCERPT_CHARS.
    final text = draft.body
        .map((part) => part.display)
        .join()
        .replaceAll(_whitespaceRun, ' ')
        .trim();
    if (text.isNotEmpty) {
      final chars = text.characters;
      return chars.length > 40 ? '${chars.take(40)}…' : text;
    }
    return draft.place.path ?? raftText(context, 'Whole Artifact');
  }

  /// Sends the batch; drafts already gone are said once (Web `toast.info`),
  /// a refusal is said above the drafts.
  Future<void> _submit(ArtifactReviewStore review) async {
    final sent = await review.submit(widget.data.card.version);
    if (!mounted) return;
    if (sent.info case final info?) {
      showRaftToast(context, info, tone: RaftToastRecipeTone.info);
    }
  }

  Future<void> _discard(ArtifactReviewStore review, String? id) async {
    final yes = await RaftConfirmDialog.show(
      context,
      RaftConfirmDialog(
        surfaceKey: const ValueKey('artifact-review-discard-dialog'),
        title: id == null
            ? icuText(
                context,
                'Discard {count, plural, one {# draft} other {# drafts}}?',
                {'count': review.drafts.length},
              )
            : raftText(context, 'Delete this draft?'),
        message: raftText(context, "This can't be undone."),
        confirmLabel: raftText(
          context,
          id == null ? 'Discard drafts' : 'Delete draft',
        ),
      ),
    );
    if (!mounted || yes != true) return;
    try {
      await review.delete(id);
      if (mounted && (id == null || _editDraft?.id == id)) {
        setState(() => _editDraft = null);
      }
    } catch (_) {
      if (mounted) {
        showRaftToast(
          context,
          raftText(context, "Couldn't delete the draft. Try again."),
        );
      }
    }
  }

  Widget _discussion(
    BuildContext context,
    List<ArtifactCommentThread> allThreads,
  ) {
    if (!store.current) return const SizedBox.shrink();
    if (store.failed) {
      return Column(
        children: [
          Text(raftText(context, "Couldn't load the comments.")),
          RaftButton(
            label: raftText(context, 'Try again'),
            onPressed: store.refresh,
          ),
        ],
      );
    }
    if (!store.loaded) {
      return Center(child: Text(raftText(context, 'Loading comments')));
    }
    final found = _searchFound(allThreads);
    final threads = [
      for (final thread in allThreads)
        if (found == null || found.threads.contains(thread.id)) thread,
    ];
    final unresolved = threads.where((thread) => !thread.resolved).toList();
    final resolved = threads.where((thread) => thread.resolved).toList();
    final resolvedOpen = found == null
        ? _resolvedOpen
        : _searchResolvedOpen ?? true;
    final children = <Widget>[
      // At a large text size the field scrolls with the list, so a phone's
      // sheet keeps room for the comments under the head.
      if (_searchOffered(allThreads) && RaftScaled.grows(context))
        _searchField(context, inList: true),
      if (found != null && threads.isEmpty)
        Semantics(
          liveRegion: true,
          child: Padding(
            key: const ValueKey('artifact-comments-search-empty'),
            padding: const EdgeInsets.symmetric(horizontal: RaftSpace.x1),
            child: Text(
              raftText(context, 'No comments match'),
              style: RaftTokens.of(context).scale(
                RaftTypeScale.footnote,
                color: RaftTokens.of(context).muted,
              ),
            ),
          ),
        ),
      if (store.reviewId != null && found == null) ...[
        if (store.review case final review?)
          ArtifactCommentBody(
            body: readCommentBody(review['body']),
            viewer: widget.data.viewer,
          )
        else
          Text(raftText(context, "This review isn't on this Artifact.")),
        RaftButton(
          label: raftText(context, 'Show all comments'),
          onPressed: store.showAll,
        ),
      ],
      if (store.cursor != null) ...[
        if (store.earlierFailed)
          Text(raftText(context, "Couldn't load earlier comments.")),
        RaftButton(
          label: raftText(
            context,
            store.earlierFailed ? 'Try again' : 'Load earlier comments',
          ),
          onPressed: store.loadingEarlier ? null : store.earlier,
        ),
      ],
      if (widget.review case final review? when found == null)
        ..._drafts(review),
      if (threads.isEmpty && found == null)
        if (widget.insert == null)
          Text(raftText(context, 'No comments yet'))
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: RaftSpace.x1),
            child: Text(
              raftText(context, 'No comments yet'),
              style: RaftTokens.of(context).scale(
                RaftTypeScale.footnote,
                color: RaftTokens.of(context).muted,
              ),
            ),
          ),
      ..._groups(unresolved, found),
      if (resolved.isNotEmpty) ...[
        if (unresolved.isNotEmpty)
          SizedBox(height: _regularSheet ? RaftSpace.x4 : RaftSpace.x2),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: RaftButton(
            key: _resolvedDisclosure,
            glyph: resolvedOpen
                ? RaftGlyph.chevronDown
                : RaftGlyph.chevronRight,
            tone: RaftButtonRecipeVariant.ghost,
            size: RaftButtonRecipeSize.md,
            label: raftFormat(context, 'Resolved ({count})', {
              'count': resolved.length,
            }),
            onPressed: _toggleResolved,
          ),
        ),
        if (resolvedOpen) ...[
          const SizedBox(height: RaftSpace.x2),
          ..._groups(resolved, found),
        ],
      ],
    ];
    // Where the landing card is among the children: the list builds only the
    // ones near its viewport, so a card far away has no context to scroll to
    // before [_stepTowardLanding] has moved the list to it.
    final landing = _landingThread;
    final at = landing == null
        ? -1
        : children.indexWhere(
            (child) =>
                child.key == ValueKey(('artifact-comment-thread', landing)),
          );
    _landingChild = at < 0 ? null : at;
    return ListView(
      key: const ValueKey('artifact-comments-list'),
      // The report sheet's handle needs its scroll position to move detents.
      controller: _discussionScroll,
      padding: const EdgeInsets.all(RaftSpace.x3),
      children: children,
    );
  }

  /// The list's search field under the head (Web
  /// `ArtifactCommentSearchField`): its first Esc and its × clear the words
  /// and keep the focus; an empty field's Esc goes on to the panel.
  /// [inList]: at a large text size the field is the list's first row, in
  /// the list's own inset, without the head's seam under it.
  Widget _searchField(BuildContext context, {bool inList = false}) {
    final t = RaftTokens.of(context);
    final label = raftText(context, 'Search comments');
    return DecoratedBox(
      key: const ValueKey('artifact-comments-search'),
      decoration: BoxDecoration(
        border: inList
            ? null
            : Border(bottom: BorderSide(color: t.ui.lineSeam)),
      ),
      child: Padding(
        padding: inList
            ? const EdgeInsets.only(bottom: RaftSpace.x2)
            : const EdgeInsets.symmetric(
                horizontal: RaftSpace.x3,
                vertical: RaftSpace.x2,
              ),
        child: Semantics(
          container: true,
          label: label,
          child: RaftInputGroup(
            size: RaftInputGroupRecipeSize.md,
            leading: const RaftInputGroupAddon.icon(RaftGlyph.search),
            controller: _search,
            hintText: label,
            semanticLabel: label,
            fieldKey: const ValueKey('artifact-comments-search-input'),
            clearLabel: raftText(context, 'Clear search'),
            clearKey: const ValueKey('artifact-comments-search-clear'),
            clearOnEscape: true,
            onClear: _clearSearch,
            onChanged: _searchFor,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final compactReport =
        widget.insert != null && RaftAdaptiveWorkspace.compactOf(context);
    final regularSheet = _regularSheet;
    final sheetChrome = compactReport || regularSheet;
    final footerBorder = Border(
      top: BorderSide(color: sheetChrome ? t.ui.lineSeam : t.ui.lineHairline),
    );
    final closeLabel = raftText(context, 'Close comments');
    return ColoredBox(
      key: const ValueKey('artifact-comments-panel'),
      color: t.ui.layerCard,
      child: ListenableBuilder(
        listenable: Listenable.merge([store, widget.review]),
        builder: (context, _) {
          // Sorted and grouped once for this build.
          final threads = store.threads;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RaftPanelHeaderBar(
                title: raftText(context, 'Comments'),
                subtitle: widget.filePath,
                columnMargin: compactReport ? RaftSpace.x4 : null,
                actions: [
                  if (sheetChrome)
                    RaftPanelAction(
                      key: const ValueKey('artifact-comments-close'),
                      responsiveRecipe: true,
                      glyph: RaftGlyph.x,
                      tooltip: closeLabel,
                      minHitExtent: RaftMetrics.touchTarget,
                      onPressed: widget.onClose,
                    )
                  else
                    RaftButton(
                      key: const ValueKey('artifact-comments-close'),
                      glyph: RaftGlyph.x,
                      tooltip: closeLabel,
                      semanticLabel: closeLabel,
                      tone: RaftButtonRecipeVariant.ghost,
                      size: RaftButtonRecipeSize.iconSm,
                      onPressed: widget.onClose,
                    ),
                ],
              ),
              if (_searchOffered(threads) && !RaftScaled.grows(context))
                _searchField(context),
              Expanded(child: _discussion(context, threads)),
              if (store.current &&
                  _canComment &&
                  store.reviewId == null &&
                  _reply == null &&
                  _edit == null &&
                  _editDraft == null)
                SafeArea(
                  top: false,
                  bottom: !regularSheet,
                  child: DecoratedBox(
                    decoration: BoxDecoration(border: footerBorder),
                    child: Padding(
                      padding: sheetChrome || widget.insert == null
                          ? EdgeInsets.fromLTRB(
                              RaftSpace.x3,
                              RaftSpace.x2 + footerBorder.top.width,
                              RaftSpace.x3,
                              RaftSpace.x3,
                            )
                          : const EdgeInsets.all(RaftSpace.x3),
                      child: _composer(),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class ArtifactCommentBody extends StatelessWidget {
  const ArtifactCommentBody({
    super.key,
    required this.body,
    required this.viewer,
    this.style,
    this.marks = const [],
  });

  final List<ArtifactCommentPart> body;
  final ArtifactViewerActor? viewer;
  final TextStyle? style;

  /// The comment list's search words, marked in the text.
  final List<String> marks;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final base =
        style ?? t.scale(RaftTypeScale.callout, color: t.ui.foreground);
    return Text.rich(
      TextSpan(
        style: base,
        children: [
          for (final part in body)
            if (part.actor case final actor?)
              raftMentionTextSpan(
                context,
                label: artifactCommentMentionLabel(context, actor),
                // Web ArtifactMention: the words are marked in it too.
                labelMarks: marks.isEmpty
                    ? null
                    : commentSearchParts(
                        artifactCommentMentionLabel(context, actor),
                        marks,
                      ),
                base: base,
                useSourceTypography: true,
                own:
                    actor.gone == null &&
                    viewer?.type == actor.type &&
                    viewer?.id == actor.id,
              )
            else
              ...commentSearchSpans(context, part.text, marks, base),
        ],
      ),
    );
  }
}

/// A mention as a comment shows it: `@` and the name.
/// The words of the line where a thread's new comments start (Web
/// `NewRepliesDivider`): "N new replies", or "N new comments" when the
/// thread itself is new.
String artifactCommentNewLabel(
  BuildContext context,
  int count, {
  required bool wholeThread,
}) {
  final locale = Localizations.localeOf(context);
  const replies = '{count, plural, one {# new reply} other {# new replies}}';
  const comments =
      '{count, plural, one {# new comment} other {# new comments}}';
  // The comments' line shares its English with the Artifacts home's count,
  // whose Chinese reads otherwise.
  final message = wholeThread
      ? raftTextZh(
          context,
          '{count, plural, one {# new comment} other {# new comments}}',
          '新评论 {count, plural, other {#}}',
        )
      : raftText(context, replies);
  return expandIcuMessage(
    message,
    {'count': count},
    oneForm:
        raftDisplayLanguageId(locale) != 'zh-cn' ||
        message == (wholeThread ? comments : replies),
    locale: locale.toLanguageTag(),
  );
}

String artifactCommentMentionLabel(BuildContext context, ArtifactActor actor) =>
    '@${actor.displayName.trim().isEmpty ? artifactCommentActorName(context, actor) : actor.displayName}';

/// [text] with the words searched for marked (Web `ArtifactSearchMarks`).
List<InlineSpan> commentSearchSpans(
  BuildContext context,
  String text,
  List<String> terms,
  TextStyle base,
) => [
  for (final (part, hit) in commentSearchParts(text, terms))
    hit ? raftSearchMatchSpan(context, part, base) : TextSpan(text: part),
];

class _ArtifactCommentImage extends StatefulWidget {
  const _ArtifactCommentImage({
    super.key,
    required this.store,
    required this.id,
  });

  final ArtifactCommentStore store;
  final String id;

  @override
  State<_ArtifactCommentImage> createState() => _ArtifactCommentImageState();
}

class _ArtifactCommentImageState extends State<_ArtifactCommentImage> {
  static const _thumbnailSize = Size(120, 90);
  late Future<Uint8List> _bytes = widget.store.api.image(widget.id);

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _bytes,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return RaftButton(
          label: raftText(context, "Couldn't load"),
          onPressed: () =>
              setState(() => _bytes = widget.store.api.image(widget.id)),
        );
      }
      if (snapshot.data case final bytes?) {
        return RaftSizedImage.memory(
          bytes,
          width: _thumbnailSize.width,
          height: _thumbnailSize.height,
          fit: BoxFit.contain,
          semanticLabel: raftText(context, 'Image'),
          evictOnDispose: true,
        );
      }
      return SizedBox(
        width: _thumbnailSize.width,
        height: _thumbnailSize.height,
        child: Center(child: Text(raftText(context, 'Loading…'))),
      );
    },
  );
}
