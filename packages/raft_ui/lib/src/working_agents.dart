import 'dart:math' as math;
import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'dismiss_scope.dart';
import 'icons.dart';
import 'inline_badge_editor.dart' show RaftTouchTargetExpander;
import 'design_primitives.dart';
import 'localization.dart';
import 'panel_layout.dart' show RaftCssText;
import 'mounted_avatar_recipe.dart';
import 'popover_surface.dart';
import 'raft/ui_tokens.dart';
import 'text_scaling.dart' show RaftChrome;
import 'theme.dart';
import 'tokens/tokens.dart' show RaftRadius, RaftTypeScale;

/// Raft Design System "Working agents" (decision 0006): working agents are
/// shown where they appear. These parts are presentation only; the caller owns
/// which agents are working, their order, authorized avatar artwork and text.
@immutable
class RaftWorkingAgent {
  const RaftWorkingAgent({
    required this.id,
    required this.name,
    required this.text,
    required this.avatar,
    this.tag,
    this.textTail,
    this.tone = RaftWorkingLineTone.normal,
    this.opens = true,
  });

  final String id, name;

  /// What the agent is doing, already localized ("Editing Flow.tsx · #25",
  /// or its state: Thinking…, Working…). With [textTail]: the part before
  /// " · ".
  final String text;

  /// Authorized artwork inside the avatar frame (pixel art or an image).
  final Widget avatar;

  /// A mono word after the name in its Working now row (a Worker's name,
  /// Web `Text.Mono size="meta"`).
  final String? tag;

  /// After [text] and " · " in its Working now row, never cut first (a
  /// Worker's time or warning); [tone] says where the warning ink goes.
  final String? textTail;
  final RaftWorkingLineTone tone;

  /// Its Working now row opens the agent. False: a plain row, no button (an
  /// agent that can't be named).
  final bool opens;
}

/// "2 agents working": the summary's accessible name and the channel line.
String raftWorkingAgentsLabel(BuildContext context, int count) => raftFormat(
  context,
  count == 1 ? '{count} agent working' : '{count} agents working',
  {'count': count},
);

/// The most faces a summary or a channel line shows; the rest only count.
const raftWorkingFaceLimit = 3;

const _faceExtent = 19.0, _faceOverlap = 5.0;

/// Up to three overlapping 19px faces, each over the one before by 5px. The
/// faces are decoration: hidden from assistive technology. A face that joins
/// after the first frame slides in and fades over about 200ms (it just appears
/// with reduced motion); nothing else moves while the work goes on.
class RaftWorkingFaces extends StatefulWidget {
  const RaftWorkingFaces({super.key, required this.agents, this.still = false});
  final List<RaftWorkingAgent> agents;

  /// No entrance either (Web `WorkingFaces still`: the agent typing line).
  final bool still;

  @override
  State<RaftWorkingFaces> createState() => _RaftWorkingFacesState();
}

class _RaftWorkingFacesState extends State<RaftWorkingFaces> {
  late Set<String> shown;
  Set<String> joined = {};

  List<RaftWorkingAgent> get _faces =>
      widget.agents.take(raftWorkingFaceLimit).toList();

  @override
  void initState() {
    super.initState();
    shown = {for (final a in _faces) a.id};
  }

  @override
  void didUpdateWidget(RaftWorkingFaces old) {
    super.didUpdateWidget(old);
    final ids = {for (final a in _faces) a.id};
    joined = ids.difference(shown);
    shown = ids;
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final faces = _faces;
    if (faces.isEmpty) return const SizedBox.shrink();
    final reduced = MediaQuery.disableAnimationsOf(context);
    final width =
        faces.length * _faceExtent - (faces.length - 1) * _faceOverlap;
    return ExcludeSemantics(
      child: SizedBox(
        key: const Key('working-agent-faces'),
        width: width,
        height: _faceExtent,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (var i = 0; i < faces.length; i++)
              Positioned(
                key: ValueKey('working-face-${faces[i].id}'),
                left: i * (_faceExtent - _faceOverlap),
                top: 0,
                child: _FaceIn(
                  animate:
                      !widget.still && !reduced && joined.contains(faces[i].id),
                  child: DecoratedBox(
                    // A panel-colour ring separates the overlapping circles.
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: t.panel, spreadRadius: 1)],
                    ),
                    child: RaftMountedAvatarFrame(
                      name: faces[i].name,
                      avatarContext: RaftMountedAvatarContext.compactList,
                      identity: RaftMountedAvatarIdentity.agent,
                      extent: _faceExtent,
                      child: faces[i].avatar,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FaceIn extends StatelessWidget {
  const _FaceIn({required this.animate, required this.child});
  final bool animate;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    if (!animate) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 200),
      // ease-slide
      curve: const Cubic(.22, 1, .36, 1),
      child: child,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset((1 - value) * -8, 0),
          child: child,
        ),
      ),
    );
  }
}

/// The summary: up to three faces and the count, which opens Working now.
/// Hidden (no zero) when nobody is working. Its accessible name is the full
/// sentence ("2 agents working").
class RaftWorkingSummary extends StatefulWidget {
  const RaftWorkingSummary({
    super.key,
    required this.agents,
    this.onOpenAgent,
    this.onFrame = false,
    this.inline = false,
    this.sentence,
    this.sentenceTail,
    this.tone = RaftWorkingLineTone.normal,
    this.title,
  });
  final bool onFrame;

  /// Sentence-only trigger inside a failed-turn line, without faces or inset.
  final bool inline;

  /// With [sentence]: the part after " · " that is never cut (a Worker's
  /// time or warning); the sentence is cut first.
  final String? sentenceTail;

  /// With [sentence]: where the line's warning ink goes.
  final RaftWorkingLineTone tone;

  /// The popover's title (default "Working now").
  final String? title;

  /// The agent typing line's form (Web 1.24 AgentTypingLine in a channel):
  /// still faces and this sentence ("3 agents working here", "Niko is
  /// typing… · 2 others working") as the trigger, Working now opening
  /// upward from the line, aligned to its start.
  final String? sentence;

  /// Working agents in the order they started.
  final List<RaftWorkingAgent> agents;

  /// Selecting a row opens the agent's page.
  final ValueChanged<String>? onOpenAgent;

  @override
  State<RaftWorkingSummary> createState() => _RaftWorkingSummaryState();
}

class _RaftWorkingSummaryState extends State<RaftWorkingSummary> {
  final portal = OverlayPortalController();
  final anchor = GlobalKey();
  final menuFocus = FocusNode(skipTraversal: true);
  bool open = false;

  void setOpen(bool next) {
    if (open == next) return;
    open = next;
    if (next) {
      portal.show();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && open) menuFocus.requestFocus();
      });
    } else {
      portal.hide();
    }
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(RaftWorkingSummary old) {
    super.didUpdateWidget(old);
    // Nobody is working any more: the summary and its popover go away.
    if (widget.agents.isEmpty) open = false;
  }

  @override
  void dispose() {
    menuFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final agents = widget.agents;
    final t = RaftTokens.of(context);
    if (agents.isEmpty && !open) return const SizedBox.shrink();
    final label = raftWorkingAgentsLabel(context, agents.length);
    final compact =
        MediaQuery.sizeOf(context).width < RaftLayoutMetrics.desktopBreakpoint;
    return TapRegion(
      groupId: this,
      onTapOutside: (_) => setOpen(false),
      child: OverlayPortal(
        controller: portal,
        overlayChildBuilder: (context) {
          final box = anchor.currentContext?.findRenderObject() as RenderBox?;
          if (box == null || !box.hasSize || agents.isEmpty) {
            return const SizedBox.shrink();
          }
          final rect = box.localToGlobal(Offset.zero) & box.size;
          return RaftBackDismiss(
            onDismiss: () => setOpen(false),
            child: CustomSingleChildLayout(
              delegate: _WorkingNowPlacement(
                rect,
                above: widget.sentence != null,
              ),
              child: TapRegion(
                groupId: this,
                child: Focus(
                  focusNode: menuFocus,
                  onKeyEvent: (_, event) {
                    if (event is KeyDownEvent &&
                        event.logicalKey == LogicalKeyboardKey.escape) {
                      setOpen(false);
                      return KeyEventResult.handled;
                    }
                    return KeyEventResult.ignored;
                  },
                  child: RaftWorkingNow(
                    agents: agents,
                    title: widget.title,
                    onOpenAgent: (id) {
                      setOpen(false);
                      widget.onOpenAgent?.call(id);
                    },
                  ),
                ),
              ),
            ),
          );
        },
        // The typing line sits 16px in from the conversation's edges (Web
        // `inset-x-5` with the trigger's `-mx-1`).
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: widget.sentence != null && !widget.inline ? 16 : 0,
          ),
          child: RaftTouchTargetExpander(
            minSize: Size.square(compact ? 44 : 0),
            child: KeyedSubtree(
              key: anchor,
              child: agents.isEmpty
                  ? const SizedBox(height: 32)
                  : widget.sentence != null
                  ? _LineButton(
                      agents: agents,
                      showFaces: !widget.inline,
                      sentence: widget.sentence!,
                      tail: widget.sentenceTail,
                      tone: widget.tone,
                      selected: open,
                      onPressed: () => setOpen(!open),
                    )
                  : _SummaryButton(
                      label: label,
                      onFrame: widget.onFrame,
                      selected: open,
                      onPressed: () => setOpen(!open),
                      // The count is fixed chrome: bounded at 1.35x like badges.
                      child: RaftChrome(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            RaftWorkingFaces(agents: agents),
                            const SizedBox(width: 6),
                            Text(
                              '${agents.length}',
                              key: const Key('working-agent-count'),
                              style: RaftTypography.mono(
                                t,
                                size: 12,
                                line: 16,
                                color: t.strong,
                              ),
                            ),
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
}

/// The typing line's trigger: still faces and the sentence, underlined on
/// hover (Web `group-hover:underline`), `text-footnote text-foreground-muted`.
class _LineButton extends StatelessWidget {
  const _LineButton({
    required this.agents,
    required this.sentence,
    required this.onPressed,
    this.tail,
    this.showFaces = true,
    this.tone = RaftWorkingLineTone.normal,
    this.selected = false,
  });
  final List<RaftWorkingAgent> agents;
  final bool showFaces;
  final String sentence;
  final String? tail;
  final RaftWorkingLineTone tone;
  final VoidCallback onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final tail = this.tail;
    TextStyle ink(bool warning, bool hovered) =>
        RaftTypography.body(
          t,
          size: 13,
          line: 18,
          weight: warning ? FontWeight.w600 : FontWeight.w400,
          color: warning ? t.colors['warning-strong'] : t.muted,
        ).copyWith(
          decoration: hovered ? TextDecoration.underline : TextDecoration.none,
          decorationThickness: 1.5,
        );
    return Semantics(
      button: true,
      label: tail == null ? sentence : '$sentence · $tail',
      expanded: selected,
      excludeSemantics: true,
      onTap: onPressed,
      child: RaftInteractive(
        key: const Key('agent-typing-trigger'),
        onPressed: onPressed,
        button: false,
        builder: (context, state) => Container(
          constraints: BoxConstraints(
            minHeight: math.max(
              24,
              MediaQuery.textScalerOf(context).scale(13) * 18 / 13,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(
              t.size('radius.chip', fallback: RaftRadius.chip),
            ),
            border: state.focusVisible ? Border.all(color: t.strong) : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showFaces) ...[
                RaftWorkingFaces(
                  agents: agents.take(raftWorkingFaceLimit).toList(),
                  still: true,
                ),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: tail == null
                    ? Text(
                        sentence,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: ink(false, state.hovered),
                      )
                    // The sentence is cut first; the tail keeps up to three
                    // quarters of the room and is cut only past that.
                    : LayoutBuilder(
                        builder: (context, box) => Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                sentence,
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.ellipsis,
                                style: ink(
                                  tone == RaftWorkingLineTone.warningAll,
                                  state.hovered,
                                ),
                              ),
                            ),
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: math.max(0, box.maxWidth * .75),
                              ),
                              child: _LineTail(
                                tail: tail,
                                warning: tone != RaftWorkingLineTone.normal,
                                style: ink(
                                  tone != RaftWorkingLineTone.normal,
                                  false,
                                ),
                                separator: ink(false, false),
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Where a working line's warning ink goes: none, its tail, or all of it.
enum RaftWorkingLineTone { normal, warningTail, warningAll }

/// " · " and the line's tail, with the warning icon when it warns.
class _LineTail extends StatelessWidget {
  const _LineTail({
    required this.tail,
    required this.warning,
    required this.style,
    required this.separator,
  });
  final String tail;
  final bool warning;
  final TextStyle style, separator;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(text: ' · ', style: separator),
        if (warning)
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 2),
              child: RaftIcon(
                RaftGlyph.triangleAlert,
                size: 14,
                color: style.color,
              ),
            ),
          ),
        TextSpan(text: tail, style: style),
      ],
    ),
    key: const Key('agent-typing-tail'),
    maxLines: 1,
    softWrap: false,
    overflow: TextOverflow.ellipsis,
  );
}

/// A ghost, small button around [child] with the summary's accessible name.
class _SummaryButton extends StatelessWidget {
  const _SummaryButton({
    required this.label,
    required this.child,
    required this.onPressed,
    this.selected = false,
    this.onFrame = false,
  });
  final String label;
  final Widget child;
  final VoidCallback onPressed;
  final bool selected;
  final bool onFrame;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Semantics(
      button: true,
      label: label,
      expanded: selected,
      excludeSemantics: true,
      onTap: onPressed,
      child: RaftInteractive(
        key: const Key('working-agents-summary'),
        onPressed: onPressed,
        tooltip: label,
        button: false,
        builder: (context, state) => Container(
          height: onFrame ? 36 : 32,
          padding: EdgeInsets.symmetric(horizontal: onFrame ? 6 : 8),
          decoration: BoxDecoration(
            color: state.hovered || state.pressed || selected
                ? t.colors[onFrame ? 'fill-frame-pressed' : 'fill-muted']
                : Colors.transparent,
            borderRadius: BorderRadius.circular(onFrame ? t.radius : 6),
            border: state.focusVisible ? Border.all(color: t.strong) : null,
          ),
          alignment: Alignment.center,
          child: child,
        ),
      ),
    );
  }
}

class _WorkingNowPlacement extends SingleChildLayoutDelegate {
  const _WorkingNowPlacement(this.anchor, {this.above = false});
  final Rect anchor;

  /// Upward from [anchor], aligned to its start (the typing line).
  final bool above;
  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(
        maxWidth: math.min(300, math.max(0, constraints.maxWidth - 16)),
        maxHeight: math.max(
          0,
          (above ? anchor.top : constraints.maxHeight - anchor.bottom) - 12,
        ),
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    if (above) {
      final left = anchor.left
          .clamp(8.0, math.max(8.0, size.width - childSize.width - 8))
          .toDouble();
      return Offset(left, anchor.top - 4 - childSize.height);
    }
    // Aligned to the end of the summary, kept 8px inside the window.
    final left = (anchor.right - childSize.width)
        .clamp(8.0, math.max(8.0, size.width - childSize.width - 8))
        .toDouble();
    return Offset(left, anchor.bottom + 4);
  }

  @override
  bool shouldRelayout(_WorkingNowPlacement old) =>
      old.anchor != anchor || old.above != above;
}

/// The Working now popover: a 300px list with one row per working agent.
class RaftWorkingNow extends StatelessWidget {
  const RaftWorkingNow({
    super.key,
    required this.agents,
    this.onOpenAgent,
    this.title,
  });
  final List<RaftWorkingAgent> agents;
  final ValueChanged<String>? onOpenAgent;

  /// The popover's title (default "Working now").
  final String? title;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return SizedBox(
      width: 300,
      child: RaftPopoverSurface(
        child: Material(
          type: MaterialType.transparency,
          child: DefaultTextStyle.merge(
            style: TextStyle(color: t.strong),
            child: Semantics(
              container: true,
              explicitChildNodes: true,
              role: SemanticsRole.dialog,
              label: title ?? raftText(context, 'Working now'),
              child: Column(
                key: const Key('working-now'),
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 44),
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: t.ui.lineSeam),
                        ),
                      ),
                      child: RaftCssText(
                        title ?? raftText(context, 'Working now'),
                        style: t.scale(RaftTypeScale.headline),
                      ),
                    ),
                  ),
                  Flexible(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: math.min(
                          420,
                          MediaQuery.sizeOf(context).height * .6,
                        ),
                      ),
                      child: ListView.builder(
                        primary: false,
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        itemCount: agents.length,
                        itemBuilder: (context, index) {
                          final agent = agents[index];
                          return RaftWorkingNowRow(
                            key: ValueKey('working-now-row-${agent.id}'),
                            agent: agent,
                            onPressed: onOpenAgent == null || !agent.opens
                                ? null
                                : () => onOpenAgent!(agent.id),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One Working now row: the agent's 27px avatar with its still yellow light,
/// its name in bold (and its mono tag) and what it is doing on up to two
/// lines. Without [onPressed] it is a plain row, not a button.
class RaftWorkingNowRow extends StatelessWidget {
  const RaftWorkingNowRow({super.key, required this.agent, this.onPressed});
  final RaftWorkingAgent agent;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final tag = agent.tag, tail = agent.textTail;
    final label = [
      tag == null ? agent.name : '${agent.name} · $tag',
      tail == null ? agent.text : '${agent.text} · $tail',
    ].join(', ');
    TextStyle ink(bool warning) => t.scale(
      RaftTypeScale.footnote,
      weight: warning ? FontWeight.w600 : null,
      color: warning
          ? t.colors['warning-strong']
          : t.colors['foreground-muted'],
    );
    final body = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ExcludeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RaftMountedAvatarFrame(
              name: agent.name,
              avatarContext: RaftMountedAvatarContext.compactRow,
              identity: RaftMountedAvatarIdentity.agent,
              presence: const RaftAvatarPresence(
                activity: RaftAvatarActivity.working,
                online: true,
              ),
              child: agent.avatar,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Flexible(
                        child: RaftCssText(
                          agent.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.scale(
                            RaftTypeScale.callout,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (tag != null) ...[
                        const SizedBox(width: 6),
                        RaftCssText(
                          tag,
                          key: const Key('working-now-tag'),
                          maxLines: 1,
                          style: t.scale(
                            RaftTypeScale.monoMeta,
                            color: t.colors['foreground-muted'],
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (tail == null)
                    RaftCssText(
                      agent.text,
                      key: const Key('working-now-text'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: ink(false),
                    )
                  else
                    // Web WorkerConversationLine `LineText wrap`: the who in
                    // its ink, the tail with the warning ink and icon.
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: agent.text,
                            style: ink(
                              agent.tone == RaftWorkingLineTone.warningAll,
                            ),
                          ),
                          TextSpan(text: ' · ', style: ink(false)),
                          if (agent.tone != RaftWorkingLineTone.normal)
                            WidgetSpan(
                              alignment: PlaceholderAlignment.middle,
                              child: Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  end: 2,
                                ),
                                child: RaftIcon(
                                  RaftGlyph.triangleAlert,
                                  size: 14,
                                  color: ink(true).color,
                                ),
                              ),
                            ),
                          TextSpan(
                            text: tail,
                            style: ink(
                              agent.tone != RaftWorkingLineTone.normal,
                            ),
                          ),
                        ],
                      ),
                      key: const Key('working-now-text'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    final onPressed = this.onPressed;
    if (onPressed == null) {
      return Semantics(container: true, label: label, child: body);
    }
    return RaftInteractive(
      onPressed: onPressed,
      semanticLabel: label,
      builder: (context, state) => Container(
        color: state.hovered || state.focusVisible || state.pressed
            ? t.colors['brand-soft']
            : null,
        child: body,
      ),
    );
  }
}

/// The start of a channel header's subtitle: up to three faces and
/// "2 agents working". The caller adds " · " and the description.
class RaftWorkingLine extends StatelessWidget {
  const RaftWorkingLine({super.key, required this.agents, required this.style});
  final List<RaftWorkingAgent> agents;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Row(
    key: const Key('channel-working-line'),
    mainAxisSize: MainAxisSize.min,
    children: [
      RaftWorkingFaces(agents: agents),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          raftWorkingAgentsLabel(context, agents.length),
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          style: style,
        ),
      ),
    ],
  );
}
