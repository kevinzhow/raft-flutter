// What a selection in an Artifact's page offers, drawn (#403). Web v1.45:
// ArtifactSelectionComposer.tsx (the Comment button at a selection, the comment card beside it,
// a touch screen's Comment toolbar and its reply bar over the keyboard), ArtifactPhoneTalkBar.tsx
// (the phone's quote strip at the page's foot), ArtifactComposeCard.tsx (what the card says it is
// on, then ×, then the box).
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import 'artifact_selection_comments.dart';

/// The comment box for an open selection; the viewer makes it (its store, drafts, file, page).
typedef ArtifactSelectionComposerBuilder = Widget Function(
  BuildContext context,
  ArtifactPageSelection selection,
);

/// Web `CARD`: one width for every card, never wider than the frame leaves it.
const _cardWidth = 320.0;

/// With a pointer, in the frame's own coordinates (Porthole's boxes are its viewport's CSS px):
/// a settled selection's Comment button at its end, and the comment card at its start once
/// pressed (or at once for a picked block).
class ArtifactSelectionPointerLayer extends StatelessWidget {
  const ArtifactSelectionPointerLayer({
    super.key,
    required this.comments,
    required this.selection,
    required this.composer,
  });

  final ArtifactSelectionComments comments;
  final ArtifactPageSelection selection;
  final ArtifactSelectionComposerBuilder composer;

  @override
  Widget build(BuildContext context) {
    final writing = selection.writing;
    return CustomSingleChildLayout(
      delegate: _BesideSelection(selection.report.rect, end: !writing),
      child: writing
          ? SizedBox(
              key: const ValueKey('artifact-review-composer'),
              width: _cardWidth,
              child: _Card(
                selection: selection,
                onClose: comments.commentSent,
                composer: composer,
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
    );
  }
}

/// Places the child under the selection's box (above it where there is no room), within the
/// frame: at its end for the button, at its start for the card (Web: a popover, side bottom).
class _BesideSelection extends SingleChildLayoutDelegate {
  const _BesideSelection(this.rect, {required this.end});

  final Rect rect;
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
      old.rect != rect || old.end != end;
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

/// A new comment's card (Web ArtifactComposeCard): what it is on, ×, then the box.
class _Card extends StatelessWidget {
  const _Card({
    required this.selection,
    required this.onClose,
    required this.composer,
  });

  final ArtifactPageSelection selection;
  final VoidCallback onClose;
  final ArtifactSelectionComposerBuilder composer;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Semantics(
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
              composer(context, selection),
            ],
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
            artifactSelectionQuote(selection.report.anchor) ?? '',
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
    this.liftToolbar = false,
  });

  final ArtifactSelectionComments comments;
  final ArtifactPageSelection selection;

  /// The phone page's foot (its status line): the quote strip there, over it.
  final bool strip;
  final ArtifactSelectionComposerBuilder composer;

  /// The drafts bar floats at the foot: the toolbar goes above it.
  final bool liftToolbar;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    if (selection.writing) {
      return Positioned(
        left: 0,
        right: 0,
        bottom: 0,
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
                          key: const ValueKey('artifact-review-comment-cancel'),
                          glyph: RaftGlyph.x,
                          semanticLabel: raftText(context, 'Cancel'),
                          tone: RaftButtonRecipeVariant.ghost,
                          size: RaftButtonRecipeSize.iconSm,
                          onPressed: comments.commentSent,
                        ),
                      ],
                    ),
                    composer(context, selection),
                  ],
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
        child: Semantics(
          container: true,
          label: raftText(context, 'Comment on the selection'),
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
      );
    }
    return Positioned(
      left: RaftSpace.x3,
      right: RaftSpace.x3,
      bottom: liftToolbar ? 64 : RaftSpace.x4,
      child: Center(
        child: Semantics(
          container: true,
          label: raftText(context, 'Comment on the selection'),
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
    );
  }
}
