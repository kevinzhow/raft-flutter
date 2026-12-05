// Web v1.45 ReferralSourcePrompt: "How did you hear about Raft?" as a
// floating card over the workspace. Presentation only: the app owns the rule,
// the choice and the request.
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../raft_ui.dart';

/// Where a floating notice goes (Web FloatingUpdateBanner, Raft DS › Toast ›
/// Where it appears): 16px above whatever holds the bottom of the page (the
/// composer, measured as the toast host measures it), never under the home
/// indicator; the trailing corner from `sm` up, centred on a phone. Never
/// taller than the room above that floor (the card scrolls inside). A child
/// of a [Stack] that fills the page.
class RaftFloatingNoticePlace extends StatefulWidget {
  const RaftFloatingNoticePlace({super.key, required this.child});
  final Widget child;

  @override
  State<RaftFloatingNoticePlace> createState() =>
      _RaftFloatingNoticePlaceState();
}

class _RaftFloatingNoticePlaceState extends State<RaftFloatingNoticePlace> {
  double _floor = 0;

  double _measure() {
    final box = context.findRenderObject();
    final toasts = RaftToastHost.maybeOf(context);
    if (toasts == null || box is! RenderBox || !box.hasSize) return 0;
    final wide =
        MediaQuery.sizeOf(context).width >= RaftLayoutMetrics.desktopBreakpoint;
    final top = toasts.avoidedTop(
      box,
      reachesBottom: wide
          ? math.max(
                  MediaQuery.paddingOf(context).bottom,
                  MediaQuery.viewInsetsOf(context).bottom,
                ) +
                1
          : null,
    );
    return top == null ? 0 : math.max(0, box.size.height - top);
  }

  @override
  Widget build(BuildContext context) {
    // The floor moves with the composer (a new attachment strip, the
    // keyboard): measured after each layout, rebuilt only when it moved.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final floor = _measure();
      if ((floor - _floor).abs() > .5) setState(() => _floor = floor);
    });
    final padding = MediaQuery.paddingOf(context);
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    final phone = MediaQuery.sizeOf(context).width < 640;
    final side = phone ? RaftSpace.x3 : RaftSpace.x4;
    return Positioned.fill(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          side,
          padding.top + RaftSpace.x4,
          side,
          math.max(_floor, math.max(padding.bottom, inset)) + RaftSpace.x4,
        ),
        child: Align(
          alignment: phone
              ? Alignment.bottomCenter
              : AlignmentDirectional.bottomEnd,
          child: ConstrainedBox(
            // `max-w-[400px]`, `max-h-[32rem]`.
            constraints: const BoxConstraints(maxWidth: 400, maxHeight: 512),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// ReferralSourcePromptCard: the title with a close ("Not now"), the sources
/// as radios (the free text under "other"), and Skip / Submit. Not a modal:
/// no backdrop and no focus taken, so the chat stays usable underneath;
/// Escape inside it is "Not now" too.
class RaftReferralSourcePromptCard extends StatelessWidget {
  const RaftReferralSourcePromptCard({
    super.key,
    required this.options,
    required this.value,
    required this.other,
    this.otherMaxLength,
    this.onChanged,
    this.failed = false,
    this.submitting = false,
    this.saving = false,
    this.onNotNow,
    this.onSkip,
    this.onSubmit,
  });

  /// `id -> label`, in display order.
  final Map<String, String> options;
  final String? value;

  /// The "other" text, shown when [value] is `other`.
  final TextEditingController other;
  final int? otherMaxLength;

  /// Null while a save is out.
  final ValueChanged<String>? onChanged;

  /// The last save did not land ("Couldn't save your answers").
  final bool failed;

  /// Submit is out (its label says Saving…); [saving] is either save.
  final bool submitting, saving;
  final VoidCallback? onNotNow, onSkip, onSubmit;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final ui = t.ui;
    String tr(String s) => raftText(context, s);
    final title = tr('How did you hear about Raft?');
    final items = [
      for (final MapEntry(key: id, value: label) in options.entries)
        RaftRadioGroupItem<String>(
          key: Key('referral-source-prompt-option-$id'),
          value: id,
          minHeight: 32,
          padding: const EdgeInsets.symmetric(vertical: RaftSpace.x1),
          child: Text(
            label,
            style: t.scale(RaftTypeScale.callout, color: ui.foreground),
          ),
        ),
    ];
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent ||
            event.logicalKey != LogicalKeyboardKey.escape ||
            onNotNow == null) {
          return KeyEventResult.ignored;
        }
        onNotNow!();
        return KeyEventResult.handled;
      },
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: title,
        liveRegion: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.all(
              Radius.circular(
                t.size('radius.container', fallback: RaftRadius.container),
              ),
            ),
            boxShadow:
                (t.dark ? RaftDark.elevationFloat : RaftLight.elevationFloat)
                    .outer,
          ),
          child: RaftCard(
            key: const Key('referral-source-prompt'),
            clip: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    RaftSpace.x4,
                    RaftSpace.x3,
                    RaftSpace.x2,
                    0,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: RaftSpace.x2,
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: RaftSpace.x1),
                          child: RaftCardTitle(Text(title)),
                        ),
                      ),
                      // `variant="ghost" size="icon-md"`, muted.
                      RaftButton(
                        key: const Key('referral-source-prompt-close'),
                        glyph: RaftGlyph.x,
                        uiSize: RaftButtonSize.iconMd,
                        uiVariant: RaftButtonVariant.ghost,
                        foreground: ui.foregroundMuted,
                        tooltip: tr('Not now'),
                        onPressed: onNotNow,
                      ),
                    ],
                  ),
                ),
                Flexible(
                  // perf-allow: seven fixed options, not a growing list.
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      RaftSpace.x4,
                      RaftSpace.x3,
                      RaftSpace.x4,
                      RaftSpace.x4,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: RaftSpace.x3,
                      children: [
                        if (failed)
                          RaftBanner(
                            description: tr(
                              "Couldn't save your answers. Try again.",
                            ),
                          ),
                        RaftRadioGroup<String>(
                          value: value,
                          spacing: 0,
                          semanticLabel: title,
                          onChanged: onChanged,
                          children: items,
                        ),
                        if (value == 'other')
                          RaftTextInput(
                            key: const Key('referral-source-prompt-other'),
                            controller: other,
                            enabled: !saving,
                            maxLength: otherMaxLength,
                            hintText: tr('Where did you hear about us?'),
                            semanticLabel: tr('Where did you hear about us?'),
                          ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    RaftSpace.x4,
                    0,
                    RaftSpace.x4,
                    RaftSpace.x4,
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: RaftSpace.x2,
                    runSpacing: RaftSpace.x2,
                    children: [
                      RaftButton(
                        key: const Key('referral-source-prompt-skip'),
                        label: tr('Skip'),
                        tone: RaftButtonRecipeVariant.ghost,
                        onPressed: saving ? null : onSkip,
                      ),
                      RaftButton(
                        key: const Key('referral-source-prompt-submit'),
                        label: submitting ? tr('Saving…') : tr('Submit'),
                        tone: RaftButtonRecipeVariant.accent,
                        onPressed: saving || value == null ? null : onSubmit,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
