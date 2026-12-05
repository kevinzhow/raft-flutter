// Server setup gate steps (packages/web/src/components/onboarding/
// ServerSetupSurveyStep.tsx, ServerSetupHandoffStep.tsx,
// ServerSetupComputerRuntimeStep.tsx, SetupSessionFooter.tsx). Presentation
// only: the app owns the projection, requests and state and passes values and
// callbacks in.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'raft_underline.dart';
import 'agent_profile.dart';
import 'auth_page.dart';
import 'banner.dart';
import 'cindy_setup_screen.dart';
import 'add_computer_dialog.dart';
import 'components.dart';
import 'css_pixel_snap.dart';
import 'design_primitives.dart';
import 'dialog_surface.dart';
import 'form_controls.dart';
import 'icons.dart';
import 'indicators.dart';
import 'keyboard_reveal.dart';
import 'localization.dart';
import 'recipes/button_variants.g.dart';
import 'raft/avatar.dart';
import 'raft/css_box.dart';
import 'raft/status.dart';
import 'raft/ui_tokens.dart';
import 'recipe_surface.dart' show RaftCssBoxDecoration;
import 'tokens/raft_tokens.g.dart';
import 'text_measure.dart';
import 'text_scaling.dart' show RaftChrome;
import 'theme.dart';

/// `sm:` breakpoint of the step footers (`flex-col-reverse gap-3
/// sm:flex-row sm:items-center sm:justify-between`).
bool _wide(BuildContext context, [double? available]) =>
    MediaQuery.sizeOf(context).width >= 640 &&
    (available == null || available >= _rowMinWidth);

/// Narrowest card that holds the `sm:flex-row` footer / header rows. Web uses
/// the viewport alone; a card in a narrower host (a pane, a test surface)
/// stacks instead of overflowing.
const double _rowMinWidth = 420;

/// Shared step frame matching Web `DialogSurface`: `rounded-dialog`,
/// `border-line-strong`, `elevation-float`, and `1px border-line-seam` dividers.
class _StepCard extends StatelessWidget {
  const _StepCard({required this.maxWidth, this.height, required this.child});
  final double maxWidth;
  final double? height;
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: RaftDialogSurface(
        child: height == null ? child : SizedBox(height: height, child: child),
      ),
    ),
  );
}

double _seamStroke(BuildContext context, RaftTokens t) =>
    raftControlBorderPx(context, t.size('border.seam', fallback: 1));
Color _seamColor(RaftTokens t) =>
    raftChromeBlend(t.ui.lineSeam, t.ui['layer-dialog']);

/// The sticker's ink outline (`border-[1.5px]`, `border.sticker`), shared
/// by the setup steps and the Pro offer's price sticker.
double raftSetupStickerStroke(BuildContext context, RaftTokens t) =>
    raftControlBorderPx(context, t.size('border.sticker', fallback: 1.5));

Widget _setupStepHeader(
  BuildContext context,
  RaftTokens tokens, {
  required bool wide,
  required Key key,
  required String title,
  String? hint,
  bool eyebrow = true,
}) => Container(
  key: key,
  padding: EdgeInsets.fromLTRB(wide ? 36 : 24, 24, wide ? 36 : 24, 16),
  decoration: BoxDecoration(
    border: Border(
      bottom: BorderSide(
        color: _seamColor(tokens),
        width: _seamStroke(context, tokens),
      ),
    ),
  ),
  child: _StepHeading(
    eyebrow: eyebrow ? raftText(context, 'Set up your server') : null,
    title: title,
    hint: hint,
  ),
);

Widget _setupStepFooter(
  BuildContext context,
  RaftTokens tokens, {
  required bool wide,
  required Widget session,
  required Widget action,

  /// The session links and the action share one row (Web `md:flex-row`
  /// on the handoff; the other steps keep `sm`).
  bool? row,
}) => Container(
  padding: EdgeInsets.symmetric(horizontal: wide ? 36 : 20, vertical: 12),
  decoration: BoxDecoration(
    border: Border(
      top: BorderSide(
        color: _seamColor(tokens),
        width: _seamStroke(context, tokens),
      ),
    ),
  ),
  child: row ?? wide
      ? LayoutBuilder(
          builder: (context, box) => Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(child: session),
              const SizedBox(width: 16),
              // Bounded, so an action too wide for the row wraps instead of
              // overflowing; the session links take what it leaves.
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: box.maxWidth * 2 / 3),
                child: action,
              ),
            ],
          ),
        )
      : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [action, const SizedBox(height: 12), session],
        ),
);

/// ServerSetupSurveyStep: header (eyebrow, title, hint), two [chip groups],
/// footer with the session link and the Continue button.
class RaftSetupSurveyCard extends StatelessWidget {
  const RaftSetupSurveyCard({
    super.key,
    required this.roles,
    required this.sources,
    required this.role,
    required this.source,
    required this.otherController,
    required this.saving,
    this.error,
    this.agentName = 'Cindy',
    this.onRole,
    this.onSource,
    this.onContinue,
    this.onSwitchServer,
    this.onDeleteServer,
    this.showDeleteServer,
  });

  /// `id -> label`, in display order.
  final Map<String, String> roles, sources;
  final String? role, source, error;
  final String agentName;

  /// The "other source" input (`maxLength 200`), shown when [source] is
  /// `other`.
  final TextEditingController otherController;
  final bool saving;
  final ValueChanged<String>? onRole, onSource;
  final VoidCallback? onContinue, onSwitchServer;
  final VoidCallback? onDeleteServer;
  final bool? showDeleteServer;

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, box) => _build(context, box.maxWidth));

  Widget _build(BuildContext context, double available) {
    final t = RaftTokens.of(context);
    final ui = t.ui;
    String tr(String s) => raftText(context, s);
    final size = MediaQuery.sizeOf(context);
    final wide = _wide(context, available), md = size.width >= 768;
    final frameHeight = md ? math.min(520.0, size.height - 48.0) : null;
    final canContinue = !saving && role != null && source != null;
    final cont = RaftPrimaryAction(
      child: RaftButton(
        key: const Key('server-setup-survey-continue'),
        label: saving ? tr('Saving…') : tr('Continue'),
        tone: RaftButtonRecipeVariant.accent,
        size: RaftButtonRecipeSize.lg,
        expand: !wide,
        onPressed: canContinue ? onContinue : null,
      ),
    );
    final body = Padding(
      padding: EdgeInsets.symmetric(horizontal: wide ? 36 : 24, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (error != null) ...[
            RaftAuthBanner(text: tr(error!)),
            const SizedBox(height: 20), // space-y-5
          ],
          _ChipGroup(
            question: tr('What best describes you?'),
            prefix: 'role',
            options: roles,
            value: role,
            onChanged: onRole,
          ),
          const SizedBox(height: 20),
          _ChipGroup(
            question: tr('How did you hear about Raft?'),
            prefix: 'source',
            options: sources,
            value: source,
            onChanged: onSource,
            trailing: source == 'other'
                ? RaftTextInput(
                    key: const Key('signup-source-other-input'),
                    controller: otherController,
                    maxLength: 200,
                    padding: const EdgeInsets.all(8),
                    style: t.scale(RaftTypeScale.callout, color: ui.foreground),
                    hintText: tr('Where did you hear about us?'),
                    semanticLabel: tr('How did you hear about Raft?'),
                  )
                : null,
          ),
        ],
      ),
    );
    return _StepCard(
      maxWidth: 720,
      height: frameHeight,
      child: Column(
        mainAxisSize: frameHeight != null ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _setupStepHeader(
            context,
            t,
            wide: wide,
            key: const Key('setup-survey-header'),
            title: raftFormat(context, 'Tell {agentName} about you', {
              'agentName': agentName,
            }),
            hint: tr(
              'She reads this before she says hello, and starts you somewhere that fits your work.',
            ),
          ),
          if (frameHeight != null)
            Expanded(child: SingleChildScrollView(child: body))
          else
            body,
          _setupStepFooter(
            context,
            t,
            wide: wide,
            session: _SessionFooter(
              onSwitchServer: onSwitchServer,
              onDeleteServer: onDeleteServer,
              showDeleteServer: showDeleteServer,
            ),
            action: cont,
          ),
        ],
      ),
    );
  }
}

/// `font-mono text-mono-meta` eyebrow, `mt-2 text-title` title, `mt-1.5 text-callout` hint.
class _StepHeading extends StatelessWidget {
  const _StepHeading({
    required this.eyebrow,
    required this.title,
    required this.hint,
  });
  final String title;
  final String? eyebrow, hint;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final ui = t.ui;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (eyebrow != null) ...[
          Text(
            eyebrow!,
            style: t.scale(
              RaftTypeScale.monoMeta,
              mono: true,
              color: ui.foregroundHint,
            ),
          ),
          const SizedBox(height: 4),
        ],
        Text(
          title,
          style: t.scale(
            RaftTypeScale.title,
            weight: FontWeight.w700,
            color: ui.foreground,
          ),
        ),
        if (hint != null) ...[
          const SizedBox(height: 6),
          Text(
            hint!,
            style: t.scale(RaftTypeScale.callout, color: ui.foregroundMuted),
          ),
        ],
      ],
    );
  }
}

class _ChipGroup extends StatelessWidget {
  const _ChipGroup({
    required this.question,
    required this.prefix,
    required this.options,
    required this.value,
    required this.onChanged,
    this.trailing,
  });
  final String question, prefix;
  final Map<String, String> options;
  final String? value;
  final ValueChanged<String>? onChanged;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            question,
            style: t.scale(
              RaftTypeScale.footnote,
              weight: FontWeight.w700,
              color: t.ui.foreground,
            ),
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final MapEntry(:key, :value) in options.entries)
              _Chip(
                key: Key('signup-$prefix-$key'),
                label: value,
                selected: this.value == key,
                onTap: onChanged == null ? null : () => onChanged!(key),
              ),
          ],
        ),
        if (trailing != null) ...[const SizedBox(height: 8), trailing!],
      ],
    );
  }
}

/// `rounded-md border border-line-muted px-3 py-1.5 text-sm font-bold
/// text-foreground-strong`; selected `bg-primary-soft shadow-raft-xs`
/// (brutal `bg-soft-signal text-black shadow-brutal-sm`), idle `bg-layer-panel`
/// (brutal `bg-white text-black`); brutal `rounded-none border-2
/// border-black`.
class _Chip extends StatelessWidget {
  const _Chip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  /// `OptionGrid`: `h-8 rounded-control border-[1.5px] px-3 text-footnote font-bold`; the chosen one is
  /// the yellow sticker (brand fill, ink border and type), the others sit on the card with the strong line. Hover
  /// lays the press overlay on the resting fill.
  Widget _raftChip(BuildContext context, RaftTokens t) {
    final ui = t.ui;
    return RaftInteractive(
      onPressed: onTap,
      semanticLabel: label,
      selected: selected,
      builder: (context, state) {
        final active = state.enabled && (state.hovered || state.pressed);
        final base = selected ? ui.brand : ui.layerCard;
        final fill = active
            ? Color.alphaBlend(
                selected ? ui.stickerPressed : ui.fillPressed,
                base,
              )
            : base;
        return RaftCssBox(
          radius: t.size('radius.control', fallback: 8),
          fill: fill,
          borderWidth: raftControlBorderPx(context, 1.5),
          borderColor: selected ? ui.stickerInk : ui.lineStrong,
          rings: [
            if (state.focusVisible)
              for (final layer in ui.focusRing.layers)
                RaftRing(layer.spread, layer.color),
          ],
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          child: Text(
            label,
            style: t.scale(
              RaftTypeScale.footnote,
              weight: FontWeight.w700,
              color: selected ? ui.stickerInk : ui.foreground,
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) =>
      _raftChip(context, RaftTokens.of(context));
}

/// SetupSessionFooter: `flex items-center gap-4 text-sm` with the muted
/// "Switch server" TextLink and the owner-only "Delete this server" one.
class _SessionFooter extends StatelessWidget {
  const _SessionFooter({
    this.onSwitchServer,
    this.onDeleteServer,
    this.showDeleteServer,
  });
  final VoidCallback? onSwitchServer, onDeleteServer;
  final bool? showDeleteServer;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    heightFactor: 1,
    child: RaftCindySessionFooter(
      onSwitchServer: onSwitchServer,
      onDeleteServer: onDeleteServer,
      showDeleteServer: showDeleteServer,
    ),
  );
}

/// The first agent could not start (Web useFirstAgentStartFailure): what the
/// handoff says instead of "takes it from here", and its next step.
@immutable
class RaftFirstAgentStartFailure {
  const RaftFirstAgentStartFailure({
    required this.agentName,
    required this.runtimeName,
    this.computerName,
    required this.signInNext,
    this.onSignIn,
    this.onSwitchRuntime,
  });
  final String agentName, runtimeName;

  /// The agent's Computer (null: "your computer").
  final String? computerName;

  /// The next step is a sign-in: the error says so, or the Computer reports
  /// the runtime signed out.
  final bool signInNext;

  /// Sign in where it can be offered (the viewer may act and the Computer is
  /// reachable): the page's primary button.
  final VoidCallback? onSignIn;

  /// Finishes setup and opens her profile, where her runtime is changed.
  final VoidCallback? onSwitchRuntime;
}

/// ServerSetupHandoffStep: avatar, title and body centred, then a footer with
/// the session link and the "Let's go" button. When the first agent could not
/// start ([startFailure]) it says so with the next step instead: Sign in or
/// Switch runtime as the primary button, "Skip for now" beside it.
class RaftSetupHandoffCard extends StatelessWidget {
  const RaftSetupHandoffCard({
    super.key,
    required this.starting,
    this.agentName = 'Cindy',
    this.onDone,
    this.onSwitchServer,
    this.onDeleteServer,
    this.showDeleteServer,
    this.startFailure,
  });
  final bool starting;
  final String agentName;
  final VoidCallback? onDone;
  final VoidCallback? onSwitchServer;
  final VoidCallback? onDeleteServer;
  final bool? showDeleteServer;
  final RaftFirstAgentStartFailure? startFailure;

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, box) => _build(context, box.maxWidth));

  Widget _build(BuildContext context, double available) {
    final t = RaftTokens.of(context);
    final ui = t.ui;
    String tr(String s) => raftText(context, s);
    final size = MediaQuery.sizeOf(context);
    final wide = _wide(context, available), md = size.width >= 768;
    // ServerSetupHandoffStep's actions: `flex-col-reverse md:flex-row`.
    final row = md && wide;
    final frameHeight = md ? math.min(520.0, size.height - 48.0) : null;
    final failure = startFailure;
    // She could not start: this only skips past the next step, so it is the
    // secondary button.
    final done = RaftButton(
      key: const Key('server-setup-handoff-done'),
      label: starting
          ? tr('Starting…')
          : tr(failure != null ? 'Skip for now' : "Let's go"),
      tone: failure != null
          ? RaftButtonRecipeVariant.default_
          : RaftButtonRecipeVariant.accent,
      size: RaftButtonRecipeSize.lg,
      expand: !row,
      onPressed: starting ? null : onDone,
    );
    final primary = failure == null
        ? null
        : failure.onSignIn != null
        ? RaftButton(
            key: const Key('first-agent-failed-sign-in'),
            label: raftFormat(context, 'Sign in to {runtime}', {
              'runtime': failure.runtimeName,
            }),
            glyph: RaftGlyph.logIn,
            tone: RaftButtonRecipeVariant.accent,
            size: RaftButtonRecipeSize.lg,
            expand: !row,
            onPressed: starting ? null : failure.onSignIn,
          )
        : !failure.signInNext && failure.onSwitchRuntime != null
        ? RaftButton(
            key: const Key('first-agent-failed-switch-runtime-action'),
            label: tr('Switch runtime'),
            tone: RaftButtonRecipeVariant.accent,
            size: RaftButtonRecipeSize.lg,
            expand: !row,
            onPressed: starting ? null : failure.onSwitchRuntime,
          )
        : null;
    // The pink action last: at the far right in the footer row, on top when
    // the footer stacks.
    final actions = primary == null
        ? done
        : row
        ? Wrap(
            alignment: WrapAlignment.end,
            spacing: 12,
            runSpacing: 12,
            children: [done, primary],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [primary, done],
          );
    final body = Padding(
      padding: EdgeInsets.symmetric(horizontal: wide ? 36 : 24, vertical: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RaftAvatarSlot(
            name: agentName,
            avatarUrl: 'pixel:mug',
            slot: RaftAvatarSlotContext.profileHero,
            sizeOverride: RaftAvatarSize.xl.extent,
          ),
          const SizedBox(height: 24),
          Text(
            failure != null
                ? tr('One more step')
                : raftFormat(context, '{agentName} takes it from here', {
                    'agentName': agentName,
                  }),
            textAlign: TextAlign.center,
            style: t.scale(
              wide ? RaftTypeScale.display : RaftTypeScale.title,
              weight: FontWeight.w700,
              color: ui.foreground,
            ),
          ),
          if (failure == null) ...[
            const SizedBox(height: 12),
            _BalancedText(
              raftFormat(
                context,
                "Your server is set up. {agentName} is waiting in your channel. She'll show you around Raft and get you working for real.",
                {'agentName': agentName},
              ),
              maxChars: 42,
              style: t.scale(RaftTypeScale.subhead, color: ui.foregroundMuted),
            ),
          ] else ...[
            const SizedBox(height: 24),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: _FirstAgentStartFailureNotice(failure: failure),
            ),
          ],
        ],
      ),
    );
    return _StepCard(
      maxWidth: 720,
      height: frameHeight,
      child: Column(
        mainAxisSize: frameHeight != null ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // SetupStepFrame: the body scrolls (ScrollArea, `min-h-full`) and
          // stays centered while it fits.
          if (frameHeight != null)
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: Center(child: body),
                  ),
                ),
              ),
            )
          else
            body,
          _setupStepFooter(
            context,
            t,
            wide: wide,
            row: row,
            session: _SessionFooter(
              onSwitchServer: onSwitchServer,
              onDeleteServer: onDeleteServer,
              showDeleteServer: showDeleteServer,
            ),
            action: actions,
          ),
        ],
      ),
    );
  }
}

/// FirstAgentStartFailureNotice: a warning Banner that says plainly what
/// happened and what to do. It holds no button (the step's footer carries the
/// action); "Or switch to another runtime." stays a link in the text.
class _FirstAgentStartFailureNotice extends StatelessWidget {
  const _FirstAgentStartFailureNotice({required this.failure});
  final RaftFirstAgentStartFailure failure;

  @override
  Widget build(BuildContext context) {
    final values = {
      'name': failure.agentName,
      'runtime': failure.runtimeName,
      'computer': failure.computerName ?? raftText(context, 'your computer'),
    };
    final switchRuntime = failure.onSwitchRuntime;
    return RaftBanner(
      key: const ValueKey('first-agent-start-failed'),
      status: RaftBannerRecipeStatus.warning,
      glyph: RaftGlyph.alertTriangle,
      title: raftFormat(context, "{name} couldn't start", values),
      descriptionBuilder: (style) => Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: raftFormat(
                context,
                failure.signInNext
                    ? "{runtime} isn't signed in on {computer}. Sign in, and {name} will start."
                    : switchRuntime != null
                    ? "{runtime} on {computer} didn't start. Switch {name} to another runtime, or restart Raft Computer there."
                    : "{runtime} on {computer} didn't start. Restart Raft Computer there, or skip for now and switch {name} to another runtime from {name}'s profile.",
                values,
              ),
            ),
            if (failure.signInNext && switchRuntime != null) ...[
              const TextSpan(text: ' '),
              ...raftRichText(
                context,
                'Or <link>switch to another runtime</link>.',
                {
                  'link': (inner) => WidgetSpan(
                    alignment: PlaceholderAlignment.baseline,
                    baseline: TextBaseline.alphabetic,
                    child: RaftTextLink(
                      key: const ValueKey('first-agent-failed-switch-runtime'),
                      label: inner,
                      variant: RaftTextLinkVariant.strong,
                      typeStyle: style.copyWith(fontWeight: FontWeight.w600),
                      onPressed: switchRuntime,
                    ),
                  ),
                },
              ),
            ],
          ],
        ),
        style: style,
      ),
    );
  }
}

/// What the Pro step's buttons are doing (Web ServerSetupUpgradeStep
/// `status`): nothing, answering on the way to pay, or answering "Maybe later".
enum RaftSetupProStatus { idle, checkout, notNow }

/// ServerSetupUpgradeStep: the Pro offer between the survey and the handoff,
/// on Free servers. An offer, not a gate: "Maybe later" sits beside "Upgrade
/// to Pro", and either answer retires the step. Two halves, as Web's
/// SetupStepFrame `md:grid-cols-[0.95fr_1.05fr]`: [offer] (the price on
/// paper) and [details] (what the owner buys); stacked below `md`.
class RaftSetupProCard extends StatelessWidget {
  const RaftSetupProCard({
    super.key,
    required this.offer,
    this.details,
    this.status = RaftSetupProStatus.idle,
    this.onNotNow,
    this.onUpgrade,
    this.onSwitchServer,
    this.onDeleteServer,
    this.showDeleteServer,
  });
  final Widget offer;
  final Widget? details;
  final RaftSetupProStatus status;
  final VoidCallback? onNotNow, onUpgrade, onSwitchServer, onDeleteServer;
  final bool? showDeleteServer;

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, box) => _build(context, box.maxWidth));

  Widget _build(BuildContext context, double available) {
    final t = RaftTokens.of(context);
    String tr(String s) => raftText(context, s);
    final size = MediaQuery.sizeOf(context);
    final wide = _wide(context, available), md = size.width >= 768;
    final frameHeight = md ? math.min(520.0, size.height - 48.0) : null;
    final busy = status != RaftSetupProStatus.idle;
    final later = RaftButton(
      key: const Key('server-setup-upgrade-not-now'),
      label: tr('Maybe later'),
      tone: RaftButtonRecipeVariant.outline,
      size: RaftButtonRecipeSize.lg,
      expand: !wide,
      onPressed: busy ? null : onNotNow,
    );
    // Leaves Raft for the Web's checkout (LeavingRaftMark).
    final upgrade = RaftPrimaryAction(
      child: RaftButton(
        key: const Key('server-setup-upgrade-checkout'),
        label: status == RaftSetupProStatus.checkout
            ? tr('Opening…')
            : tr('Upgrade to Pro'),
        semanticLabel: '${tr('Upgrade to Pro')} ${tr('(opens in a new tab)')}',
        trailingGlyph: RaftGlyph.arrowUpRight,
        tone: RaftButtonRecipeVariant.accent,
        size: RaftButtonRecipeSize.lg,
        expand: !wide,
        onPressed: busy ? null : onUpgrade,
      ),
    );
    // `flex-col-reverse sm:flex-row`: Upgrade on top when stacked.
    final actions = wide
        ? Wrap(
            alignment: WrapAlignment.end,
            spacing: 16,
            runSpacing: 12,
            children: [later, upgrade],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [upgrade, later],
          );
    final seam = BorderSide(
      color: _seamColor(t),
      width: _seamStroke(context, t),
    );
    final right = details == null
        ? null
        : Padding(
            padding: EdgeInsets.symmetric(
              horizontal: wide ? 28 : 24,
              vertical: 20,
            ),
            child: details,
          );
    final Widget body = md
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 95,
                child: Container(
                  decoration: BoxDecoration(border: Border(right: seam)),
                  // The paper fills its half however short the offer is.
                  child: LayoutBuilder(
                    builder: (context, box) => SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: box.maxHeight),
                        child: offer,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                flex: 105,
                child: SingleChildScrollView(child: right ?? const SizedBox()),
              ),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                decoration: BoxDecoration(border: Border(bottom: seam)),
                child: offer,
              ),
              ?right,
            ],
          );
    return _StepCard(
      maxWidth: 720,
      height: frameHeight,
      child: Column(
        key: const Key('server-setup-upgrade'),
        mainAxisSize: frameHeight != null ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _setupStepHeader(
            context,
            t,
            wide: wide,
            key: const Key('setup-upgrade-header'),
            title: tr('Start your team on Pro'),
          ),
          if (frameHeight != null) Expanded(child: body) else body,
          _setupStepFooter(
            context,
            t,
            wide: wide,
            session: _SessionFooter(
              onSwitchServer: busy ? null : onSwitchServer,
              onDeleteServer: busy ? null : onDeleteServer,
              showDeleteServer: showDeleteServer,
            ),
            action: actions,
          ),
        ],
      ),
    );
  }
}

/// ServerSetupDisplayStyleStep: the appearance cards (the same ones Settings
/// shows, so what is picked here is found there later). Owners meet it after
/// the survey and the Pro step, before the handoff, so Cindy's first message
/// arrives in the style they picked; invited members ([setup] false) meet the
/// same page once, without the setup eyebrow and the setup's session links.
/// Picking applies at once (the app behind restyles: the preview); Continue
/// with nothing picked keeps light, which onboarding showed so far.
class RaftSetupDisplayStyleCard extends StatelessWidget {
  const RaftSetupDisplayStyleCard({
    super.key,
    required this.picker,
    this.setup = true,
    this.onContinue,
    this.onSwitchServer,
    this.onDeleteServer,
    this.showDeleteServer,
  });
  final Widget picker;
  final bool setup;
  final VoidCallback? onContinue, onSwitchServer, onDeleteServer;
  final bool? showDeleteServer;

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, box) => _build(context, box.maxWidth));

  Widget _build(BuildContext context, double available) {
    final t = RaftTokens.of(context);
    String tr(String s) => raftText(context, s);
    final size = MediaQuery.sizeOf(context);
    final wide = _wide(context, available), md = size.width >= 768;
    final frameHeight = md ? math.min(520.0, size.height - 48.0) : null;
    final body = Padding(
      padding: EdgeInsets.symmetric(horizontal: wide ? 36 : 24, vertical: 24),
      child: picker,
    );
    return _StepCard(
      maxWidth: 720,
      height: frameHeight,
      child: Column(
        key: const Key('server-setup-display-style'),
        mainAxisSize: frameHeight != null ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _setupStepHeader(
            context,
            t,
            wide: wide,
            key: const Key('setup-display-style-header'),
            eyebrow: setup,
            title: tr('Choose your display style'),
            hint: tr(
              'Only changes what you see. You can change it anytime in Settings.',
            ),
          ),
          if (frameHeight != null)
            Expanded(child: SingleChildScrollView(child: body))
          else
            body,
          _setupStepFooter(
            context,
            t,
            wide: wide,
            session: setup
                ? _SessionFooter(
                    onSwitchServer: onSwitchServer,
                    onDeleteServer: onDeleteServer,
                    showDeleteServer: showDeleteServer,
                  )
                : const SizedBox.shrink(),
            action: RaftPrimaryAction(
              child: RaftButton(
                key: const Key('server-setup-display-style-continue'),
                label: tr('Continue'),
                tone: RaftButtonRecipeVariant.accent,
                size: RaftButtonRecipeSize.lg,
                expand: !wide,
                onPressed: onContinue,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// ServerSetupComputerRuntimeStep

/// One runtime of the setup catalog (`ServerSetupRuntimeCatalogEntry`).
@immutable
class RaftSetupRuntime {
  const RaftSetupRuntime({
    required this.id,
    required this.displayName,
    required this.abbreviation,
    required this.detected,
    required this.recommended,
    this.signedOut = false,
    this.limited = false,
    this.capabilityHint,
    this.installCommand,
  });
  final String id, displayName, abbreviation;
  final bool detected, recommended;

  /// The Computer reports it signed out: "Detected · not signed in".
  final bool signedOut;

  /// It can't take new messages while working: a Limited badge.
  final bool limited;

  /// What it lacks in Raft (English source, localized here), under its name.
  final String? capabilityHint;

  /// The macOS / Linux line that installs its CLI (runtimeInstallCommands).
  final String? installCommand;
}

/// Why the step says the Computer has not listed usable runtimes
/// (RuntimesNotReportedHint `reason`).
enum RaftSetupRuntimesHintReason {
  /// The Computer said its detection did not finish: shown at once.
  incomplete,

  /// An older Computer said nothing: shown after [RaftSetupRuntimesHint.wait].
  quiet,
}

/// RuntimesNotReportedHint: the Computer is online with no usable runtime
/// list. [waitKey] names the wait (the Computer): a different one waits
/// afresh.
@immutable
class RaftSetupRuntimesHint {
  const RaftSetupRuntimesHint({
    required this.reason,
    required this.waitKey,
    this.immediate = false,
    this.canCheckAgain = false,
    this.onCheckAgain,
    this.onStartOver,
  });

  /// RUNTIMES_NOT_REPORTED_HINT_MS.
  static const wait = Duration(seconds: 15);

  final RaftSetupRuntimesHintReason reason;
  final Object? waitKey;

  /// A Check again came back without an answer: no wait.
  final bool immediate;

  /// The person may ask the Computer (its creator or Edit Machines); else
  /// the hint says whom to ask.
  final bool canCheckAgain;
  final VoidCallback? onCheckAgain, onStartOver;
}

/// A sleeping computer of the recovery list; [lastSeen] is the preformatted
/// relative time (null: no heartbeat on record).
@immutable
class RaftSetupOfflineComputer {
  const RaftSetupOfflineComputer(this.name, {this.lastSeen});
  final String name;
  final String? lastSeen;
}

/// The "Set up your server" computer/runtime step (the Web
/// `ServerSetupComputerRuntimeStep`): header, the connect flow (command guide,
/// instructions and progress log) or the offline recovery card, the "no usable
/// runtime" picker, and the footer with the session link and Next.
class RaftSetupComputerCard extends StatefulWidget {
  const RaftSetupComputerCard({
    super.key,
    required this.computerName,
    required this.computerOnline,
    required this.waiting,
    required this.runtimeReady,
    required this.runtimeNames,
    required this.runtimeAnswered,
    required this.recommendedRuntimes,
    required this.supportedRuntimes,
    required this.offlineComputers,
    required this.recovering,
    required this.legacyDaemon,
    required this.guidePlatform,
    required this.onGuidePlatform,
    required this.guideCommands,
    this.guideInstallAndSetup,
    required this.serverSlug,
    required this.canReset,
    required this.loading,
    this.error,
    this.onStartOver,
    this.onNext,
    this.onSwitchServer,
    this.onDeleteServer,
    this.showDeleteServer,
    this.onCopyInstallCommand,
    this.detectingRuntimes = false,
    this.signInNeeded = false,
    this.signedOutRuntimeNames = const {},
    this.expandedRuntimeDefault,
    this.runtimesHint,
    this.signInNotice,
    this.agentName = 'Cindy',
  });

  /// Name of the connecting / connected computer (null: "your computer").
  final String? computerName;
  final bool computerOnline, waiting, runtimeReady, runtimeAnswered;
  final List<String> runtimeNames;
  final List<RaftSetupRuntime> recommendedRuntimes, supportedRuntimes;
  final List<RaftSetupOfflineComputer> offlineComputers;

  /// They connected a computer before; it is not running.
  final bool recovering, legacyDaemon;
  final String guidePlatform;
  final ValueChanged<String> onGuidePlatform;

  /// (install, setup) of the selected platform; null without a slug.
  final (String, String)? guideCommands;

  /// mac/Linux one-paste install + setup of the selected platform; null keeps
  /// the two steps (Web `computerInstallAndSetupCommand`).
  final String? guideInstallAndSetup;
  final String? serverSlug;
  final bool canReset, loading;
  final String? error;
  final VoidCallback? onStartOver, onNext, onSwitchServer;
  final VoidCallback? onDeleteServer;

  /// Owner-only "Delete this server" link; defaults to `onDeleteServer != null`.
  final bool? showDeleteServer;
  final void Function(String runtimeId, String command)? onCopyInstallCommand;

  /// The Computer is detecting (it said pending, or a Check again waits for
  /// its answer): "Detecting runtime…" and nothing else, whatever the last
  /// verdict was.
  final bool detectingRuntimes;

  /// Usable runtimes, every one signed out: the picker leads with Sign in.
  final bool signInNeeded;

  /// [runtimeNames] the Computer reports signed out: "(not signed in)".
  final Set<String> signedOutRuntimeNames;

  /// The row open first (the preferred runtime); null: the first
  /// recommended one.
  final String? expandedRuntimeDefault;

  /// The Computer is online without a usable runtime list.
  final RaftSetupRuntimesHint? runtimesHint;

  /// The open row of a signed-out runtime: the runtime picker's sign-in
  /// notice (RuntimeSignInNotice), supplied by the app.
  final Widget Function(RaftSetupRuntime runtime)? signInNotice;

  /// The first agent, named in the sign-in copy.
  final String agentName;

  @override
  State<RaftSetupComputerCard> createState() => _RaftSetupComputerCardState();
}

class _RaftSetupComputerCardState extends State<RaftSetupComputerCard> {
  String? expandedRuntime;

  bool get many => widget.recovering && widget.offlineComputers.length > 1;

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, box) => _build(context, box.maxWidth));

  Widget _build(BuildContext context, double available) {
    final t = RaftTokens.of(context);
    String tr(String s) => raftText(context, s);
    final size = MediaQuery.sizeOf(context);
    final wide = _wide(context, available), md = size.width >= 768;
    final sideBody = wide ? 36.0 : 20.0;
    final title = many
        ? 'Start one of your computers'
        : widget.recovering
        ? 'Start your computer'
        : 'Connect a computer';
    final body = many
        ? "They're all set up already — setup continues as soon as any one of them comes online."
        : widget.recovering
        ? "Your computer is already set up but isn't running. Start it and setup continues on its own."
        : 'A computer is the machine your agents run on. Your server needs at least one online.';
    final next = RaftButton(
      key: const Key('setup-computer-next'),
      label: widget.loading ? tr('Saving...') : tr('Next'),
      tone: RaftButtonRecipeVariant.accent,
      size: RaftButtonRecipeSize.lg,
      expand: !wide,
      onPressed: widget.loading || !widget.runtimeReady ? null : widget.onNext,
    );
    final content = Padding(
      padding: EdgeInsets.symmetric(horizontal: sideBody, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.error != null) ...[
            RaftAuthBanner(text: widget.error!),
            const SizedBox(height: 12),
          ],
          if (widget.recovering)
            _RecoveryCard(
              computers: widget.offlineComputers,
              serverSlug: widget.serverSlug,
              legacyDaemon: widget.legacyDaemon,
              many: many,
              canReset: widget.canReset,
              onStartOver: widget.onStartOver,
              guide: _guide(),
            )
          else ...[
            _guide(),
            if (!widget.computerOnline) ...[
              const SizedBox(height: 12),
              _Instructions(windows: widget.guidePlatform == 'windows'),
            ],
            const SizedBox(height: 12),
            _ProgressLog(
              computerName: widget.computerName,
              computerOnline: widget.computerOnline,
              waiting: widget.waiting,
              runtimeReady: widget.runtimeReady,
              runtimeNames: [
                for (final name in widget.runtimeNames)
                  widget.signedOutRuntimeNames.contains(name)
                      ? raftFormat(context, '{runtime} (not signed in)', {
                          'runtime': name,
                        })
                      : name,
              ],
              runtimesReported:
                  (widget.runtimeAnswered || widget.runtimeReady) &&
                  !widget.detectingRuntimes,
              runtimeSignInNeeded: widget.signInNeeded,
            ),
          ],
          if (widget.runtimesHint case final hint?) ...[
            const SizedBox(height: 12),
            _RuntimesNotReportedHint(
              key: ValueKey(('runtimes-hint', hint.waitKey)),
              hint: hint,
              computerName: widget.computerName ?? tr('your computer'),
            ),
          ],
          if (widget.computerOnline &&
              ((!widget.runtimeReady &&
                      widget.runtimeAnswered &&
                      !widget.detectingRuntimes) ||
                  widget.signInNeeded)) ...[
            const SizedBox(height: 12),
            _runtimeBox(context, t),
          ],
        ],
      ),
    );
    // `md:h-[min(720px,calc(100dvh-3rem))] md:min-h-[520px] md:overflow-hidden`.
    final cardHeight = (size.height - 48).clamp(520.0, 720.0).toDouble();
    return _StepCard(
      maxWidth: 960,
      height: md ? cardHeight : null,
      child: Column(
        mainAxisSize: md ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _setupStepHeader(
            context,
            t,
            wide: wide,
            key: const Key('setup-computer-header'),
            title: tr(title),
            hint: tr(body),
          ),
          if (md)
            Expanded(child: SingleChildScrollView(child: content))
          else
            content,
          _setupStepFooter(
            context,
            t,
            wide: wide,
            session: _SessionFooter(
              onSwitchServer: widget.onSwitchServer,
              onDeleteServer: widget.onDeleteServer,
              showDeleteServer: widget.showDeleteServer,
            ),
            action: next,
          ),
        ],
      ),
    );
  }

  Widget _guide() => RaftComputerCommandGuide(
    platform: widget.guidePlatform,
    onPlatform: widget.onGuidePlatform,
    commands: widget.guideCommands,
    installAndSetup: widget.guideInstallAndSetup,
  );

  Widget _runtimeBox(BuildContext context, RaftTokens t) {
    String tr(String s) => raftText(context, s);
    final active =
        expandedRuntime ??
        widget.expandedRuntimeDefault ??
        (widget.recommendedRuntimes.isNotEmpty
            ? widget.recommendedRuntimes.first.id
            : 'claude');
    Widget row(RaftSetupRuntime r, {bool quiet = false}) => _RuntimeRow(
      runtime: r,
      computerName: widget.computerName,
      expanded: active == r.id,
      quiet: quiet,
      onToggle: () =>
          setState(() => expandedRuntime = active == r.id ? '' : r.id),
      onCopyInstallCommand: widget.onCopyInstallCommand,
      signInNotice: widget.signInNotice,
    );
    final ui = t.ui;
    final controlRadius = t.size(
      'radius.control',
      fallback: RaftRadius.control,
    );
    return Container(
      decoration: RaftCssBoxDecoration(
        color: ui.layerCanvas,
        border: Border.all(
          color: raftChromeBlend(ui.lineSeam, ui.layerCanvas),
          width: _seamStroke(context, t),
        ),
        borderRadius: BorderRadius.all(Radius.circular(controlRadius)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(
                    widget.signInNeeded
                        ? 'Sign in to a runtime'
                        : 'No usable runtime yet',
                  ),
                  style: t.scale(
                    RaftTypeScale.callout,
                    weight: FontWeight.w700,
                    color: ui.foreground,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.signInNeeded
                      ? raftFormat(
                          context,
                          "The runtimes on {computer} aren't signed in yet. Sign in to one so {name} can start.",
                          {
                            'computer':
                                widget.computerName ?? tr('your computer'),
                            'name': widget.agentName,
                          },
                        )
                      : tr(
                          'Install one of these on this computer, then hit refresh next to Runtime.',
                        ),
                  style: t.scale(
                    RaftTypeScale.footnote,
                    color: ui.foregroundMuted,
                  ),
                ),
              ],
            ),
          ),
          _GroupLabel(
            label: tr('Recommended'),
            note: tr('Claude Code and Codex are the best-tested with Raft.'),
            first: false,
          ),
          for (final r in widget.recommendedRuntimes) row(r),
          _GroupLabel(label: tr('All supported')),
          for (final r in widget.supportedRuntimes) row(r, quiet: !r.detected),
        ],
      ),
    );
  }
}

/// RuntimesNotReportedHint: the Computer is online with no usable runtime
/// list. Says why, offers Check again to whoever may ask the Computer (whom
/// to ask to everyone else) and Start over where the server allows a reset.
/// An incomplete detection shows at once; a quiet older Computer only after
/// [RaftSetupRuntimesHint.wait], unless a Check again just came back without
/// an answer.
class _RuntimesNotReportedHint extends StatefulWidget {
  const _RuntimesNotReportedHint({
    super.key,
    required this.hint,
    required this.computerName,
  });
  final RaftSetupRuntimesHint hint;
  final String computerName;

  @override
  State<_RuntimesNotReportedHint> createState() =>
      _RuntimesNotReportedHintState();
}

class _RuntimesNotReportedHintState extends State<_RuntimesNotReportedHint> {
  Timer? _timer;
  bool _waited = false;

  bool get _wait =>
      widget.hint.reason == RaftSetupRuntimesHintReason.quiet &&
      !widget.hint.immediate;

  void _arm() {
    _timer?.cancel();
    _timer = _wait
        ? Timer(
            RaftSetupRuntimesHint.wait,
            () => setState(() => _waited = true),
          )
        : null;
  }

  @override
  void initState() {
    super.initState();
    _arm();
  }

  @override
  void didUpdateWidget(_RuntimesNotReportedHint old) {
    super.didUpdateWidget(old);
    final wasWaiting =
        old.hint.reason == RaftSetupRuntimesHintReason.quiet &&
        !old.hint.immediate;
    if (wasWaiting != _wait) _arm();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_wait && !_waited) return const SizedBox.shrink();
    final hint = widget.hint;
    String tr(String s) => raftText(context, s);
    final askable = hint.onCheckAgain != null;
    return RaftBanner(
      key: const ValueKey('onboarding-runtimes-not-reported'),
      status: RaftBannerRecipeStatus.warning,
      size: RaftBannerRecipeSize.sm,
      glyph: RaftGlyph.alertTriangle,
      descriptionBuilder: (style) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            [
              hint.reason == RaftSetupRuntimesHintReason.incomplete
                  ? tr("Runtime detection didn't finish.")
                  : raftFormat(
                      context,
                      "{computer} is online but hasn't listed its runtimes yet. Restart Raft Computer there.",
                      {'computer': widget.computerName},
                    ),
              if (askable && !hint.canCheckAgain)
                tr(
                  "Ask this Computer's creator or someone with the Edit Machines capability to check again.",
                ),
            ].join(' '),
            style: style,
          ),
          if (hint.onStartOver case final startOver?)
            Text.rich(
              TextSpan(
                children: raftRichText(
                  context,
                  'Still stuck? <link>Start over</link>.',
                  {
                    'link': (inner) => WidgetSpan(
                      alignment: PlaceholderAlignment.baseline,
                      baseline: TextBaseline.alphabetic,
                      child: RaftTextLink(
                        key: const ValueKey('onboarding-runtimes-start-over'),
                        label: inner,
                        variant: RaftTextLinkVariant.strong,
                        typeStyle: style.copyWith(fontWeight: FontWeight.w600),
                        onPressed: startOver,
                      ),
                    ),
                  },
                ),
              ),
              style: style,
            ),
        ],
      ),
      action: askable && hint.canCheckAgain
          ? RaftButton(
              key: const ValueKey('onboarding-runtimes-check-again'),
              label: tr('Check again'),
              uiVariant: RaftButtonVariant.ghost,
              uiSize: RaftButtonSize.sm,
              onPressed: hint.onCheckAgain,
            )
          : null,
    );
  }
}

/// A localized template with `{name}` slots replaced by spans (the catalog's
/// `<b>{computer}</b>` runs), so the zh word order is the catalog's.
TextSpan _template(
  BuildContext context,
  String source,
  Map<String, InlineSpan> slots, {
  TextStyle? style,
}) {
  final text = raftText(context, source);
  final children = <InlineSpan>[];
  var from = 0;
  for (final m in RegExp(r'\{(\w+)\}').allMatches(text)) {
    if (m.start > from) {
      children.add(TextSpan(text: text.substring(from, m.start)));
    }
    children.add(slots[m[1]] ?? TextSpan(text: m[0]));
    from = m.end;
  }
  if (from < text.length) children.add(TextSpan(text: text.substring(from)));
  return TextSpan(style: style, children: children);
}

TextStyle _mono(
  RaftTokens t,
  RaftTypeStyle scale, {
  FontWeight weight = FontWeight.w700,
  Color? color,
}) =>
    t.scale(scale, mono: true, weight: weight, color: color ?? t.ui.foreground);

/// `border-t border-line-hairline px-3.5 pb-1 pt-2.5` group heading.
class _GroupLabel extends StatelessWidget {
  const _GroupLabel({required this.label, this.note, this.first = false});
  final String label;
  final String? note;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final hint = t.ui.foregroundHint;
    final seam = _seamStroke(context, t);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
      decoration: first
          ? null
          : BoxDecoration(
              border: Border(
                top: BorderSide(color: t.ui.lineHairline, width: seam),
              ),
            ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: label,
              style: _mono(t, RaftTypeScale.monoMeta, color: hint),
            ),
            if (note != null) const WidgetSpan(child: SizedBox(width: 8)),
            if (note != null)
              TextSpan(
                text: note,
                style: t.scale(RaftTypeScale.monoMeta, color: hint),
              ),
          ],
        ),
      ),
    );
  }
}

class _RuntimeRow extends StatelessWidget {
  const _RuntimeRow({
    required this.runtime,
    required this.computerName,
    required this.expanded,
    required this.quiet,
    required this.onToggle,
    required this.onCopyInstallCommand,
    this.signInNotice,
  });
  final RaftSetupRuntime runtime;
  final String? computerName;
  final bool expanded, quiet;
  final VoidCallback onToggle;
  final void Function(String, String)? onCopyInstallCommand;
  final Widget Function(RaftSetupRuntime runtime)? signInNotice;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final ui = t.ui;
    String tr(String s) => raftText(context, s);
    final hint = ui.foregroundHint;
    final command = runtime.installCommand;
    final signedOut = runtime.detected && runtime.signedOut;
    final notice = signedOut ? signInNotice?.call(runtime) : null;
    final tile = runtime.recommended ? 27.0 : 24.0;
    final tileRadius = runtime.recommended
        ? t.size('radius.chip', fallback: RaftRadius.chip)
        : t.size('radius.sticker', fallback: RaftRadius.sticker);
    final seam = _seamStroke(context, t);
    final detail = t.scale(RaftTypeScale.footnote, color: ui.foregroundMuted);
    final strong = detail.copyWith(
      fontWeight: FontWeight.w700,
      color: ui.foreground,
    );
    final computer = computerName ?? tr('your computer');
    return Container(
      decoration: BoxDecoration(
        color: expanded ? ui['fill-subtle'] : null,
        border: Border(
          top: BorderSide(color: ui.lineHairline, width: seam),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RaftInteractive(
            onPressed: onToggle,
            semanticLabel: runtime.displayName,
            checked: null,
            selected: expanded,
            builder: (context, state) => DecoratedBox(
              decoration: BoxDecoration(
                color: state.enabled && (state.pressed || state.hovered)
                    ? ui['fill-subtle']
                    : null,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: LayoutBuilder(
                  builder: (context, box) => Row(
                    children: [
                      RaftCssBox(
                        width: tile,
                        height: tile,
                        radius: tileRadius,
                        fill: ui['fill-muted'],
                        alignment: Alignment.center,
                        child: Text(
                          runtime.abbreviation,
                          style: _mono(
                            t,
                            RaftTypeScale.monoMeta,
                            color: ui.foregroundMuted,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(text: runtime.displayName),
                                  // Where the picker puts it: the outline
                                  // badge after the name.
                                  if (runtime.limited) ...[
                                    const TextSpan(text: ' '),
                                    WidgetSpan(
                                      alignment: PlaceholderAlignment.middle,
                                      child: RaftBadge(
                                        key: ValueKey(
                                          'onboarding-runtime-limited-${runtime.id}',
                                        ),
                                        label: tr('Limited'),
                                        appearance:
                                            RaftBadgeRecipeAppearance.outline,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              style: t.scale(
                                runtime.recommended
                                    ? RaftTypeScale.callout
                                    : RaftTypeScale.footnote,
                                weight: FontWeight.w600,
                                color: quiet ? hint : ui.foreground,
                              ),
                            ),
                            // What it lacks in Raft: muted, under the name.
                            if (runtime.capabilityHint case final note?)
                              Text(
                                tr(note),
                                key: ValueKey(
                                  'onboarding-runtime-hint-${runtime.id}',
                                ),
                                style: t.scale(
                                  RaftTypeScale.caption,
                                  color: hint,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Signed out is something to fix: warning. Its natural
                      // width, up to half the row on a narrow phone (then it
                      // wraps); the name takes the rest.
                      ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: box.maxWidth / 2),
                        child: RaftBadge(
                          wrap: true,
                          label: signedOut
                              ? tr('Detected · not signed in')
                              : runtime.detected
                              ? tr('Detected')
                              : tr('Not detected'),
                          appearance: RaftBadgeRecipeAppearance.soft,
                          variant: signedOut
                              ? RaftBadgeRecipeVariant.warning
                              : runtime.detected
                              ? RaftBadgeRecipeVariant.success
                              : RaftBadgeRecipeVariant.muted,
                          leading: RaftStatus(
                            size: RaftStatusSize.xs,
                            variant: signedOut
                                ? RaftStatusVariant.warning
                                : runtime.detected
                                ? RaftStatusVariant.success
                                : RaftStatusVariant.default_,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      RotatedBox(
                        quarterTurns: expanded ? 1 : 0,
                        child: RaftIcon(
                          RaftGlyph.chevronRight,
                          size: 16,
                          color: ui.foregroundMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(48, 0, 14, 12),
              child: notice != null
                  ? DefaultTextStyle.merge(style: detail, child: notice)
                  : runtime.detected
                  ? Text.rich(
                      _template(
                        context,
                        runtime.id == 'claude' && !signedOut
                            ? 'Found on {computer}. This is the best-tested path - nothing to configure.'
                            : 'Found on {computer}. It is ready to use.',
                        {'computer': TextSpan(text: computer, style: strong)},
                        style: detail,
                      ),
                    )
                  : Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      runSpacing: 8,
                      children: [
                        Text.rich(
                          _template(
                            context,
                            'Install {runtime}, then restart Raft Computer to detect it.',
                            {
                              'runtime': TextSpan(
                                text: runtime.displayName,
                                style: strong,
                              ),
                            },
                            style: detail,
                          ),
                        ),
                        if (command != null && onCopyInstallCommand != null)
                          RaftInteractive(
                            onPressed: () =>
                                onCopyInstallCommand!(runtime.id, command),
                            semanticLabel: tr('Copy install command'),
                            builder: (context, state) => Opacity(
                              opacity: state.pressed ? .6 : 1,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  RaftIcon(
                                    RaftGlyph.copy,
                                    size: 12,
                                    color: t.strong,
                                  ),
                                  const SizedBox(width: 4),
                                  RaftUnderlinedText(
                                    tr('Copy install command'),
                                    style: strong,
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
        ],
      ),
    );
  }
}

/// ConnectComputerInstructions: `space-y-1.5 text-xs leading-5` numbered list.
class _Instructions extends StatelessWidget {
  const _Instructions({required this.windows});
  final bool windows;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    String tr(String s) => raftText(context, s);
    final steps = [
      tr(
        windows
            ? 'Open PowerShell and run the Install and Setup commands above.'
            : 'Paste the command above into your terminal and press Enter.',
      ),
      tr('Approve the request when it opens in your browser.'),
      tr('Your computer shows up here on its own. No need to refresh.'),
    ];
    final text = t.scale(RaftTypeScale.footnote, color: t.ui.foregroundMuted);
    final stickerRadius = t.size(
      'radius.sticker',
      fallback: RaftRadius.sticker,
    );
    final seam = _seamStroke(context, t);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, label) in steps.indexed) ...[
          if (i > 0) const SizedBox(height: 6), // space-y-1.5
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                // ds-allow: Web ServerSetupComputerRuntimeStep.tsx step marker `mt-px`
                padding: const EdgeInsets.only(top: 1),
                // ignore: raft_lints/avoid_fixed_height_text -- a fixed 16px step marker: the digit is bounded by RaftChrome and always fits
                child: RaftCssBox(
                  width: 16,
                  height: 16,
                  radius: stickerRadius / 2,
                  borderWidth: seam,
                  borderColor: t.ui.lineHairline,
                  alignment: Alignment.center,
                  child: Text(
                    '${i + 1}',
                    // The digit fills a fixed 16px box: it grows with the text
                    // size only up to the chrome bound.
                    textScaler: RaftChrome.boundedScalerOf(context),
                    style: _mono(
                      t,
                      RaftTypeScale.label,
                      color: t.ui.foregroundMuted,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(label, style: text)),
            ],
          ),
        ],
      ],
    );
  }
}

/// ConnectProgressLog: `space-y-1.5 font-mono text-xs leading-5`.
class _ProgressLog extends StatelessWidget {
  const _ProgressLog({
    required this.computerName,
    required this.computerOnline,
    required this.waiting,
    required this.runtimeReady,
    required this.runtimeNames,
    required this.runtimesReported,
    this.runtimeSignInNeeded = false,
  });
  final String? computerName;
  final bool computerOnline, waiting, runtimeReady, runtimesReported;
  final List<String> runtimeNames;

  /// Detected, and every usable runtime is signed out: the runtime line
  /// takes the rows' warning mark.
  final bool runtimeSignInNeeded;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    String tr(String s) => raftText(context, s);
    final computer = computerName ?? tr('your computer');
    final lines =
        <({String text, bool done, bool pending, bool failed, bool attention})>[
          (
            text: waiting || computerOnline
                ? tr('Request approved.')
                : tr(
                    'Waiting for you to run the command and approve it in your browser…',
                  ),
            done: waiting || computerOnline,
            pending: !waiting && !computerOnline,
            failed: false,
            attention: false,
          ),
        ];
    if (waiting || computerOnline) {
      lines.add((
        text: computerOnline
            ? raftFormat(context, '{computer} is connected.', {
                'computer': computer,
              })
            : raftFormat(context, 'Waiting for {computer} to come online…', {
                'computer': computer,
              }),
        done: computerOnline,
        pending: !computerOnline,
        failed: false,
        attention: false,
      ));
    }
    if (computerOnline) {
      final failed = !runtimeReady && runtimesReported;
      final many = runtimeNames.length != 1;
      lines.add((
        text: runtimeReady
            ? (runtimeNames.isEmpty
                  ? tr(many ? 'Runtimes detected.' : 'Runtime detected.')
                  : raftFormat(
                      context,
                      many
                          ? 'Runtimes detected: {names}.'
                          : 'Runtime detected: {names}.',
                      {'names': runtimeNames.join(', ')},
                    ))
            : tr(
                failed
                    ? 'No usable runtime found on this computer.'
                    : 'Detecting runtime…',
              ),
        done: runtimeReady && !runtimeSignInNeeded,
        pending: !runtimeReady && !failed,
        failed: failed,
        attention: runtimeReady && runtimeSignInNeeded,
      ));
    }
    return Column(
      key: const Key('setup-computer-log'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, line) in lines.indexed) ...[
          if (i > 0) const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: SizedBox(
                  width: 16,
                  height: 16,
                  child: line.done
                      ? _Tick(fill: t.ui.success, glyph: RaftGlyph.check)
                      : line.failed
                      ? _Tick(fill: t.ui.warning, glyph: RaftGlyph.x)
                      : line.attention
                      // The rows' "not signed in" mark (DS Status, warning).
                      ? const Center(
                          child: RaftStatus(variant: RaftStatusVariant.warning),
                        )
                      : line.pending
                      ? const RaftSpinner(size: 16)
                      : null,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  line.text,
                  style: _mono(
                    t,
                    RaftTypeScale.monoMeta,
                    weight: line.done || line.failed || line.attention
                        ? FontWeight.w700
                        : FontWeight.w400,
                    color: line.done || line.failed || line.attention
                        ? t.ui.foreground
                        : t.ui.foregroundMuted,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// `flex size-4 items-center justify-center rounded-sticker border-[1.5px] border-sticker-ink` tick.
class _Tick extends StatelessWidget {
  const _Tick({required this.fill, required this.glyph});
  final Color fill;
  final RaftGlyph glyph;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final ui = t.ui;
    final tickStroke = t.size('border.width.3', fallback: 3);
    return RaftCssBox(
      width: 16,
      height: 16,
      radius: t.size('radius.sticker', fallback: RaftRadius.sticker),
      fill: fill,
      borderWidth: raftSetupStickerStroke(context, t),
      borderColor: ui.stickerInk,
      alignment: Alignment.center,
      child: RaftIcon(
        glyph,
        size: 10,
        strokeWidth: tickStroke,
        color: ui.stickerInk,
      ),
    );
  }
}

/// OfflineComputerRecovery (`space-y-4`).
class _RecoveryCard extends StatelessWidget {
  const _RecoveryCard({
    required this.computers,
    required this.serverSlug,
    required this.legacyDaemon,
    required this.many,
    required this.canReset,
    required this.onStartOver,
    required this.guide,
  });
  final List<RaftSetupOfflineComputer> computers;
  final String? serverSlug;
  final bool legacyDaemon, many, canReset;
  final VoidCallback? onStartOver;
  final Widget guide;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    String tr(String s) => raftText(context, s);
    final ui = t.ui;
    final note = t.scale(RaftTypeScale.footnote, color: ui.foregroundMuted);
    Widget block(String text, List<Widget> rows) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: RaftCssPixelSnap(child: Text(text, style: note)),
        ),
        for (final (i, row) in rows.indexed) ...[
          if (i > 0) const SizedBox(height: 8),
          RaftCssPixelSnap(child: row),
        ],
      ],
    );
    final name = computers.isEmpty ? tr('your computer') : computers.first.name;
    return Column(
      key: const Key('setup-computer-recovery'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            RaftIcon(RaftGlyph.terminal, size: 16, color: ui.foreground),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                many
                    ? tr('Start one of your computers')
                    : raftFormat(context, 'Bring {computer} back online', {
                        'computer': name,
                      }),
                style: _mono(
                  t,
                  RaftTypeScale.monoMeta,
                  color: ui.foregroundMuted,
                ),
              ),
            ),
          ],
        ),
        if (computers.isNotEmpty) ...[
          const SizedBox(height: 16),
          for (final (i, c) in computers.indexed) ...[
            if (i > 0) const SizedBox(height: 8),
            RaftCssPixelSnap(child: _OfflineRow(computer: c)),
          ],
        ],
        const SizedBox(height: 16),
        if (legacyDaemon) ...[
          block(
            tr(
              'This computer was connected with the retired standalone app. Install Raft Computer on it to bring it back:',
            ),
            const [],
          ),
          guide,
        ] else ...[
          block(
            many
                ? tr(
                    'Any one of these will do — setup continues as soon as one comes online. Run this on whichever you can reach:',
                  )
                : raftFormat(
                    context,
                    "This computer is set up on /{server} but isn't connected right now. Run this on that computer to bring it back:",
                    {'server': serverSlug ?? tr('your server')},
                  ),
            const [_RecoveryCommand('raft-computer start')],
          ),
          const SizedBox(height: 16),
          block(tr("Not sure why it's offline? Check with:"), const [
            _RecoveryCommand('raft-computer status'),
            _RecoveryCommand('raft-computer doctor'),
            _RecoveryCommand('raft-computer restart'),
          ]),
        ],
        if (canReset) ...[
          const SizedBox(height: 16),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                tr(
                  many
                      ? 'None of these work?'
                      : "Can't get this computer back?",
                ),
                style: t.scale(RaftTypeScale.callout, color: ui.foreground),
              ),
              const SizedBox(width: 4),
              RaftAuthTextLink(
                key: const Key('setup-computer-start-over'),
                label: tr('Start Over'),
                onTap: onStartOver,
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _OfflineRow extends StatelessWidget {
  const _OfflineRow({required this.computer});
  final RaftSetupOfflineComputer computer;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final ui = t.ui;
    String tr(String s) => raftText(context, s);
    return RaftCssBox(
      radius: t.size('radius.control', fallback: RaftRadius.control),
      fill: ui.layerCanvas,
      borderWidth: _seamStroke(context, t),
      borderColor: ui.lineHairline,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          RaftIcon(RaftGlyph.monitor, size: 16, color: ui.foregroundMuted),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  computer.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.scale(
                    RaftTypeScale.footnote,
                    weight: FontWeight.w600,
                    color: ui.foreground,
                  ),
                ),
                Text(
                  computer.lastSeen == null
                      ? tr('Offline')
                      : raftFormat(context, 'Offline · last seen {when}', {
                          'when': computer.lastSeen,
                        }),
                  style: t.scale(
                    RaftTypeScale.label,
                    weight: FontWeight.w400,
                    color: ui.foregroundHint,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// RecoveryCommandRow: `flex items-center gap-2`, `bg-layer-code` command box
/// and a `size="icon-sm" variant="outline"` copy button.
class _RecoveryCommand extends StatefulWidget {
  const _RecoveryCommand(this.command);
  final String command;

  @override
  State<_RecoveryCommand> createState() => _RecoveryCommandState();
}

class _RecoveryCommandState extends State<_RecoveryCommand> {
  bool copied = false;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final ui = t.ui;
    return Row(
      children: [
        Expanded(
          child: RaftCssBox(
            radius: t.size('radius.control', fallback: RaftRadius.control),
            fill: t.colors['layer-code'] ?? ui.layerCard,
            borderWidth: _seamStroke(context, t),
            borderColor: ui.lineStrong,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Text(
              widget.command,
              style: _mono(
                t,
                RaftTypeScale.monoMeta,
                weight: FontWeight.w400,
                color: ui.foreground,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        RaftButton(
          label: '',
          glyph: copied ? RaftGlyph.check : RaftGlyph.copy,
          uiVariant: RaftButtonVariant.outline,
          uiSize: RaftButtonSize.iconSm,
          semanticLabel: raftFormat(context, 'Copy {command}', {
            'command': widget.command,
          }),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: widget.command));
            if (mounted) setState(() => copied = true);
          },
        ),
      ],
    );
  }
}

/// `max-w-[Nch] text-balance text-center`: the box is at most N `ch` wide and
/// the wrap width shrinks to the narrowest one that keeps the same line count,
/// so the lines come out even.
class _BalancedText extends StatelessWidget {
  const _BalancedText(this.text, {required this.maxChars, required this.style});
  final String text;
  final double maxChars;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      int lineCount(double width) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: style),
          textAlign: TextAlign.center,
          textDirection: Directionality.of(context),
        )..layout(maxWidth: width);
        final lines = painter.computeLineMetrics().length;
        painter.dispose();
        return lines;
      }

      final zeroWidth = raftTextWidth(
        TextSpan(text: '0', style: style),
        textDirection: Directionality.of(context),
      );
      final limit = (maxChars * zeroWidth).clamp(0.0, box.maxWidth);
      final lines = lineCount(limit);
      var low = 0.0, high = limit;
      for (var i = 0; i < 24; i++) {
        final mid = (low + high) / 2;
        if (lineCount(mid) <= lines) {
          high = mid;
        } else {
          low = mid;
        }
      }
      return SizedBox(
        width: high.ceilToDouble().clamp(0.0, limit),
        child: Text(text, textAlign: TextAlign.center, style: style),
      );
    },
  );
}
