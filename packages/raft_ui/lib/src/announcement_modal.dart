import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import 'announcement_markdown.dart';
import 'dialog_card.dart';
import 'localization.dart';
import 'overlays/dialog.dart';
import 'panel_layout.dart' show RaftCssText;
import 'recipe_surface.dart';
import 'recipes/announcement.g.dart';
import 'recipes/button_variants.g.dart';
import 'sized_image.dart';
import 'raft/status.dart' show RaftStatus, RaftStatusSize;
import 'raft/ui_tokens.dart';
import 'theme.dart';
import 'tokens/tokens.dart' show RaftTypeScale;

@immutable
class RaftAnnouncementImage {
  const RaftAnnouncementImage({required this.url, required this.alt});
  final String url, alt;
}

@immutable
class RaftAnnouncementLabels {
  const RaftAnnouncementLabels({
    required this.dismiss,
    required this.gotIt,
    required this.latestUpdates,
  });

  factory RaftAnnouncementLabels.of(BuildContext context) =>
      RaftAnnouncementLabels(
        dismiss: raftText(context, 'Dismiss'),
        gotIt: raftText(context, 'Got it'),
        latestUpdates: raftText(context, "What's new"),
      );

  final String dismiss, gotIt, latestUpdates;
}

class RaftAnnouncementModal extends StatefulWidget {
  const RaftAnnouncementModal({
    super.key,
    required this.title,
    required this.body,
    required this.onDismiss,
    this.label,
    this.image,
    this.ctaLabel,
    this.onCta,
    this.labels,
    this.onLink,
  }) : assert(ctaLabel == null || onCta != null);

  final String title;

  final String body;

  final String? label;
  final RaftAnnouncementImage? image;
  final String? ctaLabel;
  final VoidCallback onDismiss;
  final VoidCallback? onCta;
  final RaftAnnouncementLabels? labels;
  final ValueChanged<String>? onLink;

  @override
  State<RaftAnnouncementModal> createState() => _RaftAnnouncementModalState();
}

class _RaftAnnouncementModalState extends State<RaftAnnouncementModal> {
  final primary = FocusNode(debugLabel: 'announcement-primary');

  bool ring = true;
  bool _hadFocus = false;

  @override
  void initState() {
    super.initState();
    primary.addListener(_primaryFocus);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) primary.requestFocus();
    });
  }

  void _primaryFocus() {
    if (_hadFocus && !primary.hasFocus && ring) setState(() => ring = false);
    _hadFocus = primary.hasFocus;
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    primary.removeListener(_primaryFocus);
    primary.dispose();
    super.dispose();
  }

  bool get _hasCta => widget.ctaLabel != null;
  void _primaryAction() => _hasCta ? widget.onCta!() : widget.onDismiss();

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      if (event is KeyDownEvent) _primaryAction();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape) {
      if (event is KeyDownEvent) widget.onDismiss();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final labels = widget.labels ?? RaftAnnouncementLabels.of(context);
    return Focus(
      autofocus: true,
      skipTraversal: true,
      onKeyEvent: _key,
      child: RaftAnnouncementCard(
        title: widget.title,
        body: widget.body,
        label: widget.label ?? labels.latestUpdates,
        image: widget.image,
        labels: labels,
        ctaLabel: widget.ctaLabel,
        onDismiss: widget.onDismiss,
        onPrimary: _primaryAction,
        primaryFocusNode: primary,
        primaryFocusRing: ring,
        onLink: widget.onLink,
      ),
    );
  }
}

class RaftAnnouncementCard extends StatelessWidget {
  const RaftAnnouncementCard({
    super.key,
    required this.title,
    required this.body,
    required this.label,
    required this.labels,
    required this.onDismiss,
    required this.onPrimary,
    this.image,
    this.ctaLabel,
    this.primaryFocusNode,
    this.primaryFocusRing = false,
    this.onLink,
  });

  final String title, body, label;
  final RaftAnnouncementImage? image;
  final String? ctaLabel;
  final RaftAnnouncementLabels labels;
  final VoidCallback onDismiss, onPrimary;
  final FocusNode? primaryFocusNode;

  final bool primaryFocusRing;
  final ValueChanged<String>? onLink;

  static const maxWidth = 576.0;

  static const stackBelow = 448.0;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final rt = t.recipeTokens;
    final slots = RaftDialogSlots.of(context);
    final media = MediaQuery.of(context);
    final a = RaftAnnouncementRecipe.resolve(
      states: t.recipeStates(responsive: true),
      tokens: rt,
    );
    final width = math.min(
      a.content.maxWidth ?? maxWidth,
      math.max(0.0, media.size.width - 32),
    );
    final maxHeight = math.max(
      0.0,
      media.size.height - 32 - media.viewInsets.bottom,
    );
    final titleStyle = t.scale(RaftTypeScale.headline, weight: FontWeight.w700);
    final bodyStyle = t
        .scale(RaftTypeScale.subhead, color: t.ui.foregroundMuted)
        .copyWith(fontFamilyFallback: t.fontFallback);
    final picture = image;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: media.size.height * .7),
            child: SingleChildScrollView(
              key: const ValueKey('announcement-body'),
              padding: a.body.padding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    key: const ValueKey('announcement-header'),
                    children: [
                      Expanded(child: _Label(label)),
                      const SizedBox(width: 12),
                      RaftDialogClose(
                        onPressed: onDismiss,
                        semanticLabel: labels.dismiss,
                      ),
                    ],
                  ),
                  SizedBox(height: a.title.margin.top),
                  Semantics(
                    header: true,
                    child: RaftCssText(
                      title,
                      key: const ValueKey('announcement-title'),
                      style: titleStyle,
                    ),
                  ),
                  if (picture != null) ...[
                    SizedBox(height: a.picture.margin.top),
                    _Picture(picture),
                  ],
                  SizedBox(
                    height: picture == null
                        ? a.text.margin.top
                        : a.picture.margin.top,
                  ),
                  DefaultTextStyle(
                    key: const ValueKey('announcement-page-body'),
                    style: bodyStyle,
                    child: RaftAnnouncementMarkdown(body, onLink: onLink),
                  ),
                ],
              ),
            ),
          ),
        ),
        Container(
          key: const ValueKey('announcement-footer'),
          padding: a.footer.padding,
          child: _Footer(
            primary: RaftRecipeButton(
              key: const ValueKey('announcement-ok'),
              variant: RaftButtonRecipeVariant.accent,
              size: RaftButtonRecipeSize.md,
              autoHeight: true,
              fontWeight: FontWeight.w700,
              focusNode: primaryFocusNode,
              focusRing: primaryFocusRing,
              label: ctaLabel ?? labels.gotIt,
              onPressed: onPrimary,
            ),
          ),
        ),
      ],
    );
    return Center(
      child: Semantics(
        scopesRoute: true,
        namesRoute: true,
        explicitChildNodes: true,
        label: title,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: width, maxHeight: maxHeight),
          child: SizedBox(
            width: width,
            child: Material(
              type: MaterialType.transparency,
              child: RaftRecipeBox(
                key: const ValueKey('announcement-modal'),
                style: slots.content,
                tokens: rt,
                width: width,
                padding: EdgeInsets.zero,
                clip: !false,
                child: content,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Row(
      children: [
        RaftStatus(size: RaftStatusSize.md, color: t.ui['attention-400']),
        const SizedBox(width: 8),
        Expanded(
          child: RaftCssText(
            text,
            key: const ValueKey('announcement-label'),
            style: t
                .scale(RaftTypeScale.caption, color: t.ui.foregroundMuted)
                .copyWith(fontFamilyFallback: t.fontFallback),
          ),
        ),
      ],
    );
  }
}

class _Picture extends StatelessWidget {
  const _Picture(this.image);
  final RaftAnnouncementImage image;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final radius = BorderRadius.circular(
      t.size('radius.container', fallback: 10),
    );
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Container(
        key: const ValueKey('announcement-picture'),
        decoration: BoxDecoration(
          borderRadius: radius,
          color: t.ui['fill-muted'],
        ),
        clipBehavior: Clip.antiAlias,
        child: LayoutBuilder(
          builder: (context, box) => RaftSizedImage.network(
            image.url,
            width: box.maxWidth,
            height: box.maxHeight,
            fit: BoxFit.fill,
            semanticLabel: image.alt,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}

class _Footer extends MultiChildRenderObjectWidget {
  _Footer({required Widget primary}) : super(children: [primary]);

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderFooter();
}

class _FooterParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderFooter extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _FooterParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _FooterParentData> {
  static const _gap = 12.0;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _FooterParentData) {
      child.parentData = _FooterParentData();
    }
  }

  List<RenderBox> get _children {
    final out = <RenderBox>[];
    for (var c = firstChild; c != null; c = childAfter(c)) {
      out.add(c);
    }
    return out;
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _layout(constraints, dry: true);

  @override
  void performLayout() => size = _layout(constraints, dry: false);

  Size _layout(BoxConstraints constraints, {required bool dry}) {
    final width = constraints.maxWidth;
    final children = _children;
    Size measure(RenderBox c, BoxConstraints box) =>
        dry ? c.getDryLayout(box) : (c..layout(box, parentUsesSize: true)).size;
    void place(RenderBox c, Offset offset) {
      if (!dry) (c.parentData! as _FooterParentData).offset = offset;
    }

    if (width + 2 * 28 < stackBelow) {
      var y = 0.0;
      for (final c in children) {
        final s = measure(c, BoxConstraints.tightFor(width: width));
        place(c, Offset(0, y));
        y += s.height + _gap;
      }
      return constraints.constrain(Size(width, y - _gap));
    }
    final loose = BoxConstraints(maxWidth: width);
    final sizes = [for (final c in children) measure(c, loose)];
    final total =
        sizes.fold<double>(0, (sum, s) => sum + s.width) +
        _gap * (sizes.length - 1);
    if (total <= width) {
      final height = sizes.fold<double>(0, (m, s) => math.max(m, s.height));
      for (var i = 0; i < children.length; i++) {
        final x = i == 0 && children.length > 1 ? 0.0 : width - sizes[i].width;
        place(children[i], Offset(x, (height - sizes[i].height) / 2));
      }
      return constraints.constrain(Size(width, height));
    }
    var y = 0.0;
    for (var i = 0; i < children.length; i++) {
      final x = i == 0 && children.length > 1 ? 0.0 : width - sizes[i].width;
      place(children[i], Offset(x, y));
      y += sizes[i].height + _gap;
    }
    return constraints.constrain(Size(width, y - _gap));
  }

  static const stackBelow = RaftAnnouncementCard.stackBelow;

  @override
  double computeMinIntrinsicHeight(double width) =>
      getDryLayout(BoxConstraints(maxWidth: width)).height;
  @override
  double computeMaxIntrinsicHeight(double width) =>
      computeMinIntrinsicHeight(width);
  @override
  double computeMinIntrinsicWidth(double height) => 0;
  @override
  double computeMaxIntrinsicWidth(double height) => 0;

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
