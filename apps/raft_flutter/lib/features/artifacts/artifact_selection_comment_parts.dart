// What a selection in an Artifact's page offers, drawn (#403). Web v1.45:
// ArtifactSelectionComposer.tsx (the Comment button at a selection, the comment card beside it,
// a touch screen's Comment toolbar and its reply bar over the keyboard), ArtifactPhoneTalkBar.tsx
// (the phone's quote strip at the page's foot), ArtifactComposeCard.tsx (what the card says it is
// on, then ×, then the box).
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import 'artifact_selection_comments.dart';

/// The comment box for an open selection; the viewer makes it (its store, drafts, file, page).
/// [armed]: the box is there at the page's word and takes no focus yet (Web `autoFocusKey`).
typedef ArtifactSelectionComposerBuilder = Widget Function(
  BuildContext context,
  ArtifactPageSelection selection, {
  required bool armed,
});

/// Web `CARD`: one width for every card, never wider than the frame leaves it.
const _cardWidth = 320.0;

/// How long what a page's report put on screen takes no press and no focus (Web
/// `PAGE_COMMENT_ARM_MS`, Porthole THREAT_MODEL §6).
const artifactSelectionArmMs = 500;

/// Armed for [artifactSelectionArmMs] from each new [armKey], from its first frame (Web
/// `useArmed`). While armed, what the builder draws takes no press (each one wraps it in an
/// [AbsorbPointer]), so a report that moved a button under the pointer never takes the person's
/// click, and a box a report opened takes the focus only once it is over. A press the person
/// makes on what has been still since before then opens and focuses at once: the key is the
/// selection's, and pressing Comment on it keeps that key.
///
/// It sits above the choice between the Comment button and the box, so pressing Comment is not
/// a new arming.
class ArtifactSelectionArming extends StatefulWidget {
  const ArtifactSelectionArming({
    super.key,
    required this.armKey,
    required this.builder,
  });

  final int armKey;
  final Widget Function(BuildContext context, bool armed) builder;

  @override
  State<ArtifactSelectionArming> createState() =>
      _ArtifactSelectionArmingState();
}

class _ArtifactSelectionArmingState extends State<ArtifactSelectionArming> {
  bool armed = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _arm();
  }

  @override
  void didUpdateWidget(ArtifactSelectionArming old) {
    super.didUpdateWidget(old);
    if (old.armKey != widget.armKey) _arm();
  }

  void _arm() {
    _timer?.cancel();
    armed = true;
    // A timer, not an event: the guard is a fixed time from when it appeared (Web `useArmed`).
    _timer = Timer(const Duration(milliseconds: artifactSelectionArmMs), () {
      if (mounted) setState(() => armed = false);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, armed);
}

/// With a pointer, in the frame's own coordinates (Porthole's boxes are its viewport's CSS px):
/// a settled selection's Comment button at its end, and the comment card at its start once
/// pressed (or at once for a picked block).
class ArtifactSelectionPointerLayer extends StatelessWidget {
  const ArtifactSelectionPointerLayer({
    super.key,
    required this.comments,
    required this.selection,
    required this.composer,
    required this.onCancel,
  });

  final ArtifactSelectionComments comments;
  final ArtifactPageSelection selection;
  final ArtifactSelectionComposerBuilder composer;

  /// The card's ×: what is written in the box goes with it (Web ArtifactComposeCard's `cancel`,
  /// `discardLocal` then `onClose`), nothing kept for it on this device.
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final writing = selection.writing;
    return ArtifactSelectionArming(
      armKey: selection.key,
      builder: (context, armed) => CustomSingleChildLayout(
        delegate: _BesideSelection(selection.report, end: !writing),
        // Absorbed, not passed on: a press meant for what moved at the page's word reaches
        // neither it nor the page under it (Web's `inert` with its `guardPress`). Only the
        // card or button itself: the layout fills the frame, and the page around them stays live.
        child: AbsorbPointer(
          absorbing: armed,
          child: writing
              ? SizedBox(
                  key: const ValueKey('artifact-review-composer'),
                  width: _cardWidth,
                  child: _Card(
                    selection: selection,
                    onClose: onCancel,
                    composer: composer,
                    armed: armed,
                  ),
                )
              : RaftPopoverSurface(
                  key: const ValueKey('artifact-review-options'),
                  // The surface paints no padding of its own (popover_surface.dart).
                  child: Padding(
                    padding: const EdgeInsets.all(RaftSpace.x1),
                    child: _CommentNow(onPressed: comments.commentNow),
                  ),
                ),
        ),
      ),
    );
  }
}

/// Places the child under the selection's box (above it where there is no room), within the
/// frame: at its end for the button, at its start for the card (Web: a popover, side bottom).
class _BesideSelection extends SingleChildLayoutDelegate {
  const _BesideSelection(this.report, {required this.end});

  final ArtifactSelectedReport report;
  final bool end;
  static const _gap = RaftSpace.x1, _margin = RaftSpace.x2;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.loose(
        Size(
          math.max(0, constraints.maxWidth - 2 * _margin),
          math.max(0, constraints.maxHeight - 2 * _margin),
        ),
      );

  @override
  Offset getPositionForChild(Size size, Size child) {
    // The selection's last line, clipped to the frame this lays out in (Web `selectionPlace`).
    final rect = artifactSelectionBox(report, size);
    final x = (end ? rect.right - child.width : rect.left)
        .clamp(_margin, math.max(_margin, size.width - child.width - _margin))
        .toDouble();
    var y = rect.bottom + _gap;
    if (y + child.height > size.height - _margin) {
      final above = rect.top - _gap - child.height;
      y = above >= _margin
          ? above
          : math.max(_margin, size.height - _margin - child.height);
    }
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(_BesideSelection old) =>
      !identical(old.report, report) || old.end != end;
}

class _CommentNow extends StatelessWidget {
  const _CommentNow({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => RaftButton(
    key: const ValueKey('artifact-review-comment-now'),
    label: raftText(context, 'Comment'),
    glyph: RaftGlyph.addComment,
    tone: RaftButtonRecipeVariant.ghost,
    size: RaftButtonRecipeSize.sm,
    onPressed: onPressed,
  );
}

class _Clear extends StatelessWidget {
  const _Clear({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => RaftButton(
    key: const ValueKey('artifact-review-clear-selection'),
    glyph: RaftGlyph.x,
    semanticLabel: raftText(context, 'Clear selection'),
    tone: RaftButtonRecipeVariant.ghost,
    size: RaftButtonRecipeSize.iconSm,
    onPressed: onPressed,
  );
}

/// The open card keeps the focus of what is inside it.
///
/// A press on the card's quote, or on the viewer around it, unfocuses the box to its enclosing
/// scope (Flutter's desktop `onTapOutside`). Without this one that is the scope above the whole
/// viewer, where the viewer's own Escape no longer sees the key: the shell takes it instead, and
/// on a desktop it collapsed an expanded side panel while the card stayed open. Web has no such
/// hole, its Escape is a document listener over the surface (artifactDismissLayer.ts 11-18).
/// When the card goes, the focus goes back to what had it before (the viewer), the way
/// [RaftDismissScope] leaves its own surface, so the Escape after it reaches the viewer too.
class _CardFocus extends StatefulWidget {
  const _CardFocus({required this.child});

  final Widget child;

  @override
  State<_CardFocus> createState() => _CardFocusState();
}

class _CardFocusState extends State<_CardFocus> {
  final node = FocusScopeNode(debugLabel: 'artifact comment card');

  @override
  void deactivate() {
    if (node.hasFocus) {
      node.canRequestFocus = false;
      node.unfocus(disposition: UnfocusDisposition.previouslyFocusedChild);
    }
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    node.canRequestFocus = true;
  }

  @override
  void dispose() {
    node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FocusScope(node: node, child: widget.child);
}

/// A new comment's card (Web ArtifactComposeCard): what it is on, ×, then the box.
class _Card extends StatelessWidget {
  const _Card({
    required this.selection,
    required this.onClose,
    required this.composer,
    required this.armed,
  });

  final ArtifactPageSelection selection;
  final VoidCallback onClose;
  final ArtifactSelectionComposerBuilder composer;
  final bool armed;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return _CardFocus(
      child: Semantics(
        container: true,
        label: raftText(context, 'Comment'),
        child: RaftPopoverSurface(
          child: Padding(
            padding: const EdgeInsets.all(RaftSpace.x3),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: RaftSpace.x2,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: RaftSpace.x2,
                  children: [
                    Expanded(
                      child: Text(
                        artifactSelectionPlace(selection.report.anchor),
                        key: const ValueKey('artifact-review-quote'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.scale(
                          RaftTypeScale.footnote,
                          color: t.ui.foregroundMuted,
                        ),
                      ),
                    ),
                    RaftButton(
                      key: const ValueKey('artifact-review-comment-cancel'),
                      glyph: RaftGlyph.x,
                      semanticLabel: raftText(context, 'Cancel'),
                      tone: RaftButtonRecipeVariant.ghost,
                      size: RaftButtonRecipeSize.iconSm,
                      onPressed: onClose,
                    ),
                  ],
                ),
                composer(context, selection, armed: armed),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The selection's words on one line, after the strip's mark (Web `selectionQuoteText`).
class _QuoteLine extends StatelessWidget {
  const _QuoteLine({required this.selection, required this.textKey});

  final ArtifactPageSelection selection;
  final Key textKey;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final quote = artifactSelectionQuote(selection.report.anchor);
    return Row(
      spacing: RaftSpace.x2,
      children: [
        Container(
          // ds-allow: Web quote mark `w-0.5` (ArtifactPhoneTalkBar.tsx:597)
          width: 2,
          // ds-allow: Web quote mark `h-3.5` (ArtifactPhoneTalkBar.tsx:597)
          height: 14,
          decoration: BoxDecoration(
            color: t.colors['line-strong'],
            // ds-allow: Web quote mark `rounded-full` on a 2px bar
            borderRadius: BorderRadius.circular(1),
          ),
        ),
        Expanded(
          child: Text(
            // The page's own words, isolated as Web's `PageText` isolates them.
            quote == null ? '' : artifactPageText(quote),
            key: textKey,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.scale(RaftTypeScale.footnote, color: t.ui.foreground),
          ),
        ),
      ],
    );
  }
}

/// On a touch screen, at the foot of the page (the body's own coordinates): a settled
/// selection's quote strip on the phone page (Web ArtifactPhoneTalkBar, #460), else the Comment
/// toolbar (Web ArtifactTouchSelectionToolbar); once Comment is pressed, the reply bar with the
/// quote over the keyboard (Web SelectionBox `touchBar`). The page's long-press selection, its
/// handles and the system's Copy and Share stay the page's: nothing here covers the selection.
class ArtifactSelectionTouchLayer extends StatelessWidget {
  const ArtifactSelectionTouchLayer({
    super.key,
    required this.comments,
    required this.selection,
    required this.strip,
    required this.composer,
    required this.onCancel,
    this.liftToolbar = false,
  });

  final ArtifactSelectionComments comments;
  final ArtifactPageSelection selection;

  /// The phone page's foot (its status line): the quote strip there, over it.
  final bool strip;
  final ArtifactSelectionComposerBuilder composer;

  /// The bar's ×: what is written in the box goes with it (as the card's × does).
  final VoidCallback onCancel;

  /// The drafts bar floats at the foot: the toolbar goes above it.
  final bool liftToolbar;

  @override
  Widget build(BuildContext context) =>
      ArtifactSelectionArming(armKey: selection.key, builder: _layer);

  /// Nothing the page's report put there takes a press while it is armed (Web's `inert` on the
  /// toolbar, the quote strip and the bar); the page under it hears none of it either.
  Widget _guard({required bool armed, required Widget child}) =>
      AbsorbPointer(absorbing: armed, child: child);

  Widget _layer(BuildContext context, bool armed) {
    final t = RaftTokens.of(context);
    if (selection.writing) {
      return Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        child: _guard(
          armed: armed,
          child: Semantics(
            container: true,
            label: raftText(context, 'Comment'),
            child: DecoratedBox(
              key: const ValueKey('artifact-review-composer'),
              decoration: BoxDecoration(
                color: t.popover,
                border: Border(top: BorderSide(color: t.ui.lineSeam)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: RaftSpace.x2,
                    end: RaftSpace.x2,
                    bottom: RaftSpace.x2,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _QuoteLine(
                              selection: selection,
                              textKey: const ValueKey(
                                'artifact-review-composer-quote',
                              ),
                            ),
                          ),
                          RaftButton(
                            key: const ValueKey(
                              'artifact-review-comment-cancel',
                            ),
                            glyph: RaftGlyph.x,
                            semanticLabel: raftText(context, 'Cancel'),
                            tone: RaftButtonRecipeVariant.ghost,
                            size: RaftButtonRecipeSize.iconSm,
                            onPressed: onCancel,
                          ),
                        ],
                      ),
                      composer(context, selection, armed: armed),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    if (strip) {
      return Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        child: _guard(
          armed: armed,
          child: Semantics(
            container: true,
            label: raftTextKeyed(
              context,
              'Comment on the selection',
              'artifacts.review.optionsLabel',
            ),
            child: DecoratedBox(
              key: const ValueKey('artifact-phone-selection-quote'),
              decoration: BoxDecoration(
                color: t.ui.layerCard,
                border: Border(top: BorderSide(color: t.ui.lineSeam)),
              ),
              child: SafeArea(
                top: false,
                child: ConstrainedBox(
                  // ds-allow: Web strip `min-h-10` (ArtifactPhoneTalkBar.tsx:593)
                  constraints: const BoxConstraints(minHeight: 40),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: RaftSpace.x3,
                      end: RaftSpace.x1,
                    ),
                    child: Row(
                      spacing: RaftSpace.x1,
                      children: [
                        Expanded(
                          child: _QuoteLine(
                            selection: selection,
                            textKey: const ValueKey(
                              'artifact-phone-selection-quote-text',
                            ),
                          ),
                        ),
                        _CommentNow(onPressed: comments.commentNow),
                        _Clear(onPressed: comments.commentSent),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    // Web ArtifactTouchSelectionToolbar: `bottom-[calc(4rem+env(safe-area-inset-bottom))]` over
    // the drafts bar, else `bottom-[max(1rem,calc(env(safe-area-inset-bottom)+0.5rem))]`. The
    // toolbar clears the home indicator, as the quote strip and the bar do with their SafeArea.
    final inset = MediaQuery.paddingOf(context).bottom;
    return Positioned(
      left: RaftSpace.x3,
      right: RaftSpace.x3,
      bottom: liftToolbar
          ? 64 + inset
          : math.max(RaftSpace.x4, inset + RaftSpace.x2),
      // The toolbar alone: the band of page on either side of it stays live.
      child: Center(
        child: _guard(
          armed: armed,
          child: Semantics(
            container: true,
            label: raftTextKeyed(
              context,
              'Comment on the selection',
              'artifacts.review.optionsLabel',
            ),
            child: RaftPopoverSurface(
              key: const ValueKey('artifact-review-options'),
              child: Padding(
                padding: const EdgeInsets.all(RaftSpace.x1),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _CommentNow(onPressed: comments.commentNow),
                    _Clear(onPressed: comments.commentSent),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
