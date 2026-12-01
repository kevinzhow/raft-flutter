import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'raft_underline.dart';
import 'agent_profile.dart';
import 'auth_page.dart';
import 'cindy_setup_screen.dart';
import 'add_computer_dialog.dart';
import 'components.dart';
import 'css_pixel_snap.dart';
import 'design_primitives.dart';
import 'form_controls.dart';
import 'icons.dart';
import 'keyboard_reveal.dart';
import 'localization.dart';
import 'recipes/button_variants.g.dart';
import 'raft/css_box.dart';
import 'raft/ui_tokens.dart';
import 'recipe_surface.dart' show RaftCssBoxDecoration;
import 'tokens/tokens.dart' show RaftTypeScale;
import 'text_measure.dart';
import 'text_scaling.dart' show RaftChrome, RaftScaled;
import 'theme.dart';

bool _wide(BuildContext context, [double? available]) =>
    MediaQuery.sizeOf(context).width >= 640 &&
    (available == null || available >= _rowMinWidth);

const double _rowMinWidth = 420;

BorderSide _hairlineSide(RaftTokens t, {Color? color}) =>
    BorderSide(color: color ?? t.colors['line-hairline']!, width: 1);

BoxDecoration _mutedBox(
  RaftTokens t, {
  Color? color,
  double radius = 6,
  List<BoxShadow>? boxShadow,
}) => RaftCssBoxDecoration(
  color: color,
  border: Border.all(color: t.colors['line-muted']!, width: 1),
  borderRadius: BorderRadius.circular(radius),
  boxShadow: boxShadow,
);

TextStyle _mutedHeading(
  RaftTokens t, {
  double size = 12,
  double line = 20,
  Color? color,
}) => RaftTypography.heading(
  t,
  size: size,
  line: line,
  weight: FontWeight.w400,
  color: color ?? t.muted,
);

Widget _stepCard(
  BuildContext context, {
  required double maxWidth,
  bool rounded = true,
  required Widget child,
}) {
  final t = RaftTokens.of(context);
  return Material(
    type: MaterialType.transparency,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Container(
        decoration: RaftCssBoxDecoration(
          color: t.panel,
          border: Border.all(color: t.colors['line-muted']!, width: 1),
          borderRadius: rounded ? BorderRadius.circular(8) : null,
          boxShadow: t.themeShadows.md.outer,
        ),
        child: ClipRRect(
          borderRadius: rounded ? BorderRadius.circular(7) : BorderRadius.zero,
          child: child,
        ),
      ),
    ),
  );
}

Widget _stepHeader(
  RaftTokens t, {
  required Key key,
  required EdgeInsets padding,
  required String eyebrow,
  required String title,
  required String hint,
}) => Container(
  key: key,
  padding: padding,
  decoration: BoxDecoration(border: Border(bottom: _hairlineSide(t))),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        eyebrow,
        style: TextStyle(
          fontFamily: t.monoFont,
          fontSize: 10,
          height: 15 / 10,
          fontWeight: FontWeight.w700,
          color: t.muted,
        ),
      ),
      const SizedBox(height: 8),
      Text(title, style: RaftTypography.heading(t, size: 20, line: 28)),
      const SizedBox(height: 4),
      Text(hint, style: _mutedHeading(t)),
    ],
  ),
);

Widget _responsiveActionFooter({
  required bool wide,
  required Widget action,
  VoidCallback? onSwitchServer,
  VoidCallback? onDeleteServer,
  bool? showDeleteServer,
}) {
  final sessionFooter = Align(
    alignment: AlignmentDirectional.centerStart,
    heightFactor: 1,
    child: RaftCindySessionFooter(
      onSwitchServer: onSwitchServer,
      onDeleteServer: onDeleteServer,
      showDeleteServer: showDeleteServer,
    ),
  );
  if (wide) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(child: sessionFooter),
        action,
      ],
    );
  }
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [action, sessionFooter],
  );
}

Widget _chipGroup(
  BuildContext context, {
  required String question,
  required String prefix,
  required Map<String, String> options,
  required String? value,
  required ValueChanged<String>? onChanged,
  Widget? trailing,
}) {
  final t = RaftTokens.of(context);
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      Text(question, style: RaftTypography.heading(t, size: 14, line: 20)),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final MapEntry(:key, value: label) in options.entries)
            _chip(
              context,
              t,
              key: Key('signup-$prefix-$key'),
              label: label,
              selected: value == key,
              onTap: onChanged == null ? null : () => onChanged(key),
            ),
        ],
      ),
      ?trailing,
    ],
  );
}

Widget _chip(
  BuildContext context,
  RaftTokens t, {
  required Key key,
  required String label,
  required bool selected,
  required VoidCallback? onTap,
}) {
  final ui = t.ui;
  return RaftInteractive(
    key: key,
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

  final Map<String, String> roles, sources;
  final String? role, source, error;
  final String agentName;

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
    String tr(String s) => raftText(context, s);
    final wide = _wide(context, available);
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
    return _stepCard(
      context,
      maxWidth: 620,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _stepHeader(
            t,
            key: const Key('setup-survey-header'),
            padding: const EdgeInsets.fromLTRB(32, 28, 32, 20),
            eyebrow: tr('Set up your server'),
            title: raftFormat(context, 'Tell {agentName} about you', {
              'agentName': agentName,
            }),
            hint: tr(
              'She reads this before she says hello, and starts you somewhere that fits your work.',
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 20, // space-y-5
              children: [
                if (error case final error?) RaftAuthBanner(text: tr(error)),
                _chipGroup(
                  context,
                  question: tr('What best describes you?'),
                  prefix: 'role',
                  options: roles,
                  value: role,
                  onChanged: onRole,
                ),
                _chipGroup(
                  context,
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
                          style: const TextStyle(fontSize: 14, height: 20 / 14),
                          hintText: tr('Where did you hear about us?'),
                          semanticLabel: tr('How did you hear about Raft?'),
                        )
                      : null,
                ),
                _responsiveActionFooter(
                  wide: wide,
                  action: cont,
                  onSwitchServer: onSwitchServer,
                  onDeleteServer: onDeleteServer,
                  showDeleteServer: showDeleteServer,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class RaftSetupHandoffCard extends StatelessWidget {
  const RaftSetupHandoffCard({
    super.key,
    required this.starting,
    this.agentName = 'Cindy',
    this.onDone,
    this.onSwitchServer,
    this.onDeleteServer,
    this.showDeleteServer,
  });
  final bool starting;
  final String agentName;
  final VoidCallback? onDone;
  final VoidCallback? onSwitchServer;
  final VoidCallback? onDeleteServer;
  final bool? showDeleteServer;

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, box) => _build(context, box.maxWidth));

  Widget _build(BuildContext context, double available) {
    final t = RaftTokens.of(context);
    String tr(String s) => raftText(context, s);
    final wide = _wide(context, available);
    final done = RaftButton(
      key: const Key('server-setup-handoff-done'),
      label: starting ? tr('Starting…') : tr("Let's go"),
      tone: RaftButtonRecipeVariant.accent,
      size: RaftButtonRecipeSize.lg,
      expand: !wide,
      onPressed: starting ? null : onDone,
    );
    return _stepCard(
      context,
      maxWidth: 560,
      rounded: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(32, 36, 32, 28),
            child: Column(
              children: [
                DecoratedBox(
                  decoration: RaftCssBoxDecoration(boxShadow: null),
                  child: RaftAvatarSlot(
                    name: agentName,
                    avatarUrl: 'pixel:mug',
                    slot: RaftAvatarSlotContext.profileTile,
                    sizeOverride: 104,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  raftFormat(context, '{agentName} takes it from here', {
                    'agentName': agentName,
                  }),
                  textAlign: TextAlign.center,
                  style: RaftTypography.heading(
                    t,
                    size: 24,
                    line: 32,
                    weight: RaftTypography.black(t),
                    color: t.strong,
                  ),
                ),
                const SizedBox(height: 12),
                _balancedText(
                  raftFormat(
                    context,
                    "Your server is set up. {agentName} is waiting in your channel. She'll show you around Raft and get you working for real.",
                    {'agentName': agentName},
                  ),
                  maxChars: 42,
                  style: _mutedHeading(t, size: 16, line: 26),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            decoration: BoxDecoration(
              border: Border(
                top: _hairlineSide(t, color: t.colors['line-muted']!),
              ),
            ),
            child: _responsiveActionFooter(
              wide: wide,
              action: done,
              onSwitchServer: onSwitchServer,
              onDeleteServer: onDeleteServer,
              showDeleteServer: showDeleteServer,
            ),
          ),
        ],
      ),
    );
  }
}

@immutable
class RaftSetupRuntime {
  const RaftSetupRuntime({
    required this.id,
    required this.displayName,
    required this.abbreviation,
    required this.detected,
    required this.recommended,
  });
  final String id, displayName, abbreviation;
  final bool detected, recommended;
}

@immutable
class RaftSetupOfflineComputer {
  const RaftSetupOfflineComputer(this.name, {this.lastSeen});
  final String name;
  final String? lastSeen;
}

const _runtimeInstallCommands = {
  'claude': 'npm install -g @anthropic-ai/claude-code',
  'codex': 'npm install -g @openai/codex',
};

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
  });

  final String? computerName;
  final bool computerOnline, waiting, runtimeReady, runtimeAnswered;
  final List<String> runtimeNames;
  final List<RaftSetupRuntime> recommendedRuntimes, supportedRuntimes;
  final List<RaftSetupOfflineComputer> offlineComputers;

  final bool recovering, legacyDaemon;
  final String guidePlatform;
  final ValueChanged<String> onGuidePlatform;

  final (String, String)? guideCommands;

  final String? guideInstallAndSetup;
  final String? serverSlug;
  final bool canReset, loading;
  final String? error;
  final VoidCallback? onStartOver, onNext, onSwitchServer;
  final VoidCallback? onDeleteServer;

  final bool? showDeleteServer;
  final void Function(String runtimeId, String command)? onCopyInstallCommand;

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
        : 'A computer is where your agents run. Your server needs at least one online.';
    final next = RaftButton(
      key: const Key('setup-computer-next'),
      label: widget.loading ? tr('Saving...') : tr('Next'),
      tone: RaftButtonRecipeVariant.accent,
      size: RaftButtonRecipeSize.lg,
      expand: !wide,
      onPressed: widget.loading || !widget.runtimeReady ? null : widget.onNext,
    );
    final footer = Container(
      padding: EdgeInsets.symmetric(horizontal: sideBody, vertical: 12),
      decoration: BoxDecoration(border: Border(top: _hairlineSide(t))),
      child: _responsiveActionFooter(
        wide: wide,
        action: next,
        onSwitchServer: widget.onSwitchServer,
        onDeleteServer: widget.onDeleteServer,
        showDeleteServer: widget.showDeleteServer,
      ),
    );
    final content = Padding(
      padding: EdgeInsets.symmetric(horizontal: sideBody, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          if (widget.error case final error?) RaftAuthBanner(text: error),
          if (widget.recovering)
            _buildRecoveryCard(context, t, _guide())
          else ...[
            _guide(),
            if (!widget.computerOnline)
              _buildInstructions(
                context,
                t,
                windows: widget.guidePlatform == 'windows',
              ),
            _buildProgressLog(context, t),
          ],
          if (widget.computerOnline &&
              !widget.runtimeReady &&
              widget.runtimeAnswered)
            _runtimeBox(context, t),
        ],
      ),
    );
    final cardHeight = (size.height - 48).clamp(520.0, 720.0).toDouble();
    return _stepCard(
      context,
      maxWidth: 960,
      child: SizedBox(
        height: md ? cardHeight - 2 : null,
        child: Column(
          mainAxisSize: md ? MainAxisSize.max : MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _stepHeader(
              t,
              key: const Key('setup-computer-header'),
              padding: EdgeInsets.fromLTRB(
                wide ? 36 : 24,
                24,
                wide ? 36 : 24,
                16,
              ),
              eyebrow: tr('Set up your server'),
              title: tr(title),
              hint: tr(body),
            ),
            if (md)
              Expanded(child: SingleChildScrollView(child: content))
            else
              content,
            footer,
          ],
        ),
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
        (widget.recommendedRuntimes.isNotEmpty
            ? widget.recommendedRuntimes.first.id
            : 'claude');
    Widget row(RaftSetupRuntime r, {bool quiet = false}) => _buildRuntimeRow(
      context,
      t,
      r,
      expanded: active == r.id,
      quiet: quiet,
      onToggle: () =>
          setState(() => expandedRuntime = active == r.id ? '' : r.id),
    );
    return Container(
      decoration: _mutedBox(t),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  tr('No usable runtime yet'),
                  style: RaftTypography.heading(t, size: 14, line: 20),
                ),
                Text(
                  tr(
                    'Install one of these on this computer, then hit refresh next to Runtime.',
                  ),
                  style: _mutedHeading(t, line: 16),
                ),
              ],
            ),
          ),
          _runtimeGroupLabel(
            t,
            tr('Recommended'),
            note: tr('Claude Code and Codex are the best-tested with Raft.'),
          ),
          for (final r in widget.recommendedRuntimes) row(r),
          _runtimeGroupLabel(t, tr('All supported')),
          for (final r in widget.supportedRuntimes) row(r, quiet: !r.detected),
        ],
      ),
    );
  }

  Widget _buildRuntimeRow(
    BuildContext context,
    RaftTokens t,
    RaftSetupRuntime runtime, {
    required bool expanded,
    required bool quiet,
    required VoidCallback onToggle,
  }) {
    String tr(String s) => raftText(context, s);
    final hint = t.colors['foreground-hint']!;
    final command = _runtimeInstallCommands[runtime.id];
    final tile = runtime.recommended ? 28.0 : 24.0;
    final badgeFill = runtime.detected
        ? t.colors['success-soft']!
        : t.colors['layer-inset']!;
    final badgeText = runtime.detected ? t.colors['success-strong']! : hint;
    final detail = TextStyle(
      fontFamily: t.headingFont,
      fontSize: 11,
      height: 20 / 11,
      color: t.muted,
      leadingDistribution: TextLeadingDistribution.even,
    );
    final strong = detail.copyWith(
      fontWeight: FontWeight.w700,
      color: t.strong,
    );
    final computer = widget.computerName ?? tr('your computer');
    return Container(
      decoration: BoxDecoration(
        color: expanded ? t.colors['fill-muted']!.withValues(alpha: .4) : null,
        border: Border(top: _hairlineSide(t)),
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
                    ? t.colors['fill-muted']!.withValues(alpha: .6)
                    : null,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Row(
                  spacing: 10,
                  children: [
                    Container(
                      width: tile,
                      height: tile,
                      alignment: Alignment.center,
                      decoration: _mutedBox(t, color: t.panel),
                      child: Text(
                        runtime.abbreviation,
                        style: _mono(t, 9, 13.5),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        runtime.displayName,
                        style: RaftTypography.heading(
                          t,
                          size: runtime.recommended ? 13 : 12,
                          line: runtime.recommended ? 19.5 : 16,
                          color: quiet ? hint : t.ink,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: _mutedBox(t, color: badgeFill, radius: 2),
                      child: Text(
                        runtime.detected ? tr('Detected') : tr('Not detected'),
                        style: _mono(t, 9, 13.5, color: badgeText),
                      ),
                    ),
                    RotatedBox(
                      quarterTurns: expanded ? 1 : 0,
                      child: RaftIcon(
                        RaftGlyph.chevronRight,
                        size: 15,
                        color: quiet ? hint : t.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(48, 0, 14, 12),
              child: runtime.detected
                  ? Text.rich(
                      _template(
                        context,
                        runtime.id == 'claude'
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
                        if (command != null &&
                            widget.onCopyInstallCommand != null)
                          RaftInteractive(
                            onPressed: () => widget.onCopyInstallCommand!(
                              runtime.id,
                              command,
                            ),
                            semanticLabel: tr('Copy Install Command'),
                            builder: (context, state) => Opacity(
                              opacity: state.pressed ? .6 : 1,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                spacing: 4,
                                children: [
                                  RaftIcon(
                                    RaftGlyph.copy,
                                    size: 12,
                                    color: t.strong,
                                  ),
                                  RaftUnderlinedText(
                                    tr('Copy Install Command'),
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

  Widget _buildProgressLog(BuildContext context, RaftTokens t) {
    String tr(String s) => raftText(context, s);
    final computer = widget.computerName ?? tr('your computer');
    final online = widget.computerOnline;
    final approved = widget.waiting || online;
    final runtimesReported = widget.runtimeAnswered || widget.runtimeReady;
    final lines = <({String text, bool done, bool pending, bool failed})>[
      (
        text: approved
            ? tr('Request approved.')
            : tr(
                'Waiting for you to run the command and approve it in your browser…',
              ),
        done: approved,
        pending: !approved,
        failed: false,
      ),
      if (approved)
        (
          text: online
              ? raftFormat(context, '{computer} is connected.', {
                  'computer': computer,
                })
              : raftFormat(context, 'Waiting for {computer} to come online…', {
                  'computer': computer,
                }),
          done: online,
          pending: !online,
          failed: false,
        ),
    ];
    if (online) {
      final failed = !widget.runtimeReady && runtimesReported;
      final many = widget.runtimeNames.length != 1;
      lines.add((
        text: widget.runtimeReady
            ? (widget.runtimeNames.isEmpty
                  ? tr(many ? 'Runtimes detected.' : 'Runtime detected.')
                  : raftFormat(
                      context,
                      many
                          ? 'Runtimes detected: {names}.'
                          : 'Runtime detected: {names}.',
                      {'names': widget.runtimeNames.join(', ')},
                    ))
            : tr(
                failed
                    ? 'No usable runtime found on this computer.'
                    : 'Detecting runtime…',
              ),
        done: widget.runtimeReady,
        pending: !widget.runtimeReady && !failed,
        failed: failed,
      ));
    }
    Widget tick(Color fill, RaftGlyph glyph) => Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        border: Border.all(color: Colors.black, width: 2),
      ),
      child: RaftIcon(glyph, size: 10, strokeWidth: 4, color: t.ink),
    );
    return Column(
      key: const Key('setup-computer-log'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        for (final line in lines)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: SizedBox(
                  width: 16,
                  height: 16,
                  child: line.done
                      ? tick(t.product.brutalLime, RaftGlyph.check)
                      : line.failed
                      ? tick(t.product.brutalOrange, RaftGlyph.x)
                      : line.pending
                      ? const RaftSpinner(size: 16)
                      : null,
                ),
              ),
              Expanded(
                child: Text(
                  line.text,
                  style: _mono(
                    t,
                    12,
                    20,
                    weight: line.done || line.failed
                        ? FontWeight.w700
                        : FontWeight.w400,
                    color: line.done || line.failed ? t.strong : t.muted,
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildRecoveryCard(BuildContext context, RaftTokens t, Widget guide) {
    String tr(String s) => raftText(context, s);
    final note = _mutedHeading(t);
    Widget block(String text, List<Widget> rows) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        RaftCssPixelSnap(child: Text(text, style: note)),
        for (final row in rows) RaftCssPixelSnap(child: row),
      ],
    );
    final computers = widget.offlineComputers;
    final name = computers.isEmpty ? tr('your computer') : computers.first.name;
    return Column(
      key: const Key('setup-computer-recovery'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Row(
          spacing: 8,
          children: [
            RaftIcon(RaftGlyph.terminal, size: 16, color: t.strong),
            Expanded(
              child: Text(
                many
                    ? tr('Start one of your computers')
                    : raftFormat(context, 'Bring {computer} back online', {
                        'computer': name,
                      }),
                style: _mono(t, 10, 15, color: t.muted),
              ),
            ),
          ],
        ),
        if (computers.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              for (final c in computers)
                RaftCssPixelSnap(child: _offlineRow(context, t, c)),
            ],
          ),
        if (widget.legacyDaemon)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              RaftCssPixelSnap(
                child: Text(
                  tr(
                    'This computer was connected with the retired standalone app. Install Raft Computer on it to bring it back:',
                  ),
                  style: note,
                ),
              ),
              guide,
            ],
          )
        else ...[
          block(
            many
                ? tr(
                    'Any one of these will do — setup continues as soon as one comes online. Run this on whichever you can reach:',
                  )
                : raftFormat(
                    context,
                    "This computer is set up on /{server} but isn't connected right now. Run this on that computer to bring it back:",
                    {'server': widget.serverSlug ?? tr('your server')},
                  ),
            const [_RecoveryCommand('raft-computer start')],
          ),
          block(tr("Not sure why it's offline? Check with:"), const [
            _RecoveryCommand('raft-computer status'),
            _RecoveryCommand('raft-computer doctor'),
            _RecoveryCommand('raft-computer restart'),
          ]),
        ],
        if (widget.canReset)
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                tr(
                  many
                      ? 'None of these work?'
                      : "Can't get this computer back?",
                ),
                style: _mutedHeading(t, size: 14, color: t.ink),
              ),
              const SizedBox(width: 4),
              RaftAuthTextLink(
                key: const Key('setup-computer-start-over'),
                label: tr('Start Over'),
                onTap: widget.onStartOver,
              ),
            ],
          ),
      ],
    );
  }
}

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
  double size,
  double line, {
  FontWeight weight = FontWeight.w700,
  Color? color,
}) => TextStyle(
  fontFamily: t.monoFont,
  fontSize: size,
  height: line / size,
  fontWeight: weight,
  color: color ?? t.strong,
  leadingDistribution: TextLeadingDistribution.even,
);

Widget _runtimeGroupLabel(RaftTokens t, String label, {String? note}) {
  final hint = t.colors['foreground-hint']!;
  return Container(
    padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
    decoration: BoxDecoration(border: Border(top: _hairlineSide(t))),
    child: Text.rich(
      strutStyle: StrutStyle(
        fontFamily: t.headingFont,
        fontSize: 16,
        height: 1.5,
        forceStrutHeight: true,
      ),
      TextSpan(
        children: [
          TextSpan(
            text: label,
            style: _mono(t, 10, 15, color: hint),
          ),
          if (note != null) ...[
            const WidgetSpan(child: SizedBox(width: 8)),
            TextSpan(
              text: note,
              style: _mutedHeading(t, size: 10, line: 15, color: hint),
            ),
          ],
        ],
      ),
    ),
  );
}

Widget _buildInstructions(
  BuildContext context,
  RaftTokens t, {
  required bool windows,
}) {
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
  final text = _mutedHeading(t);
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 6, // space-y-1.5
    children: [
      for (final (i, label) in steps.indexed)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Padding(
              // ds-allow: Web ServerSetupComputerRuntimeStep.tsx step marker `mt-px`
              padding: const EdgeInsets.only(top: 1),
              // ignore: raft_lints/avoid_fixed_height_text -- a fixed 16px step marker: the digit is bounded by RaftChrome and always fits
              child: Container(
                width: 16,
                height: 16,
                alignment: Alignment.center,
                decoration: _mutedBox(t, radius: 2),
                child: Text(
                  '${i + 1}',
                  textScaler: RaftChrome.boundedScalerOf(context),
                  style: _mono(t, 9, 13.5, color: t.muted),
                ),
              ),
            ),
            Expanded(child: Text(label, style: text)),
          ],
        ),
    ],
  );
}

Widget _offlineRow(
  BuildContext context,
  RaftTokens t,
  RaftSetupOfflineComputer computer,
) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
  decoration: _mutedBox(t, color: t.panel),
  child: Row(
    spacing: 12,
    children: [
      RaftIcon(RaftGlyph.monitor, size: 16, color: t.muted),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              computer.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: RaftTypography.heading(t, size: 12, line: 16),
            ),
            RaftScaled.lineBox(
              context,
              height: 16.5,
              child: Text(
                computer.lastSeen == null
                    ? raftText(context, 'Offline')
                    : raftFormat(context, 'Offline · last seen {when}', {
                        'when': computer.lastSeen,
                      }),
                style: _mutedHeading(
                  t,
                  size: 11,
                  line: 16.5,
                  color: t.colors['foreground-hint'],
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  ),
);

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
    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: RaftCssBoxDecoration(
              color: Colors.black,
              border: Border.all(color: t.colors['line-strong']!, width: 1),
              borderRadius: BorderRadius.circular(6),
              boxShadow: t.themeShadows.sm.outer,
            ),
            child: Text(
              widget.command,
              style: _mono(
                t,
                12,
                16,
                weight: FontWeight.w400,
                color: t.product.brutalLime,
              ),
            ),
          ),
        ),
        RaftButton(
          label: '',
          glyph: copied ? RaftGlyph.check : RaftGlyph.copy,
          variant: RaftControlVariant.outline,
          size: RaftButtonRecipeSize.iconSm,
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

Widget _balancedText(
  String text, {
  required double maxChars,
  required TextStyle style,
}) => LayoutBuilder(
  builder: (context, box) {
    final direction = Directionality.of(context);
    int lineCount(double width) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textAlign: TextAlign.center,
        textDirection: direction,
      )..layout(maxWidth: width);
      final lines = painter.computeLineMetrics().length;
      painter.dispose();
      return lines;
    }

    final zeroWidth = raftTextWidth(
      TextSpan(text: '0', style: style),
      textDirection: direction,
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
