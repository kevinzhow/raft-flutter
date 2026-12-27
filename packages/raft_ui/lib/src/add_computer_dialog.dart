// Web packages/web/src/components/machine/AddMachineDialog.tsx +
// ComputerCommandGuide.tsx (v1.24.0): "Connect computer" (the install + setup
// command per platform while waiting; nothing is registered on the server
// until a computer actually connects), then "Computer connected" (name it).
// The app performs the requests through the callbacks.

import 'dart:async';

import 'package:flutter/material.dart';

import '../raft_ui.dart';

class RaftAddComputerConnection {
  const RaftAddComputerConnection({
    required this.hostname,
    this.os,
    this.requiresConfirmation = false,
  });
  final String hostname;
  final String? os;
  final bool requiresConfirmation;
  bool get loadingDetails =>
      hostname.trim().isEmpty || (os ?? '').trim().isEmpty;
}

/// Web AddMachineDialog `alreadyAttached` (#171): the command ran on a
/// Computer already attached to this server; nothing to approve or wait for.
class RaftAddComputerAlreadyAttached {
  const RaftAddComputerAlreadyAttached({this.machineName});
  final String? machineName;
}

class RaftAddComputerDialog extends StatefulWidget {
  const RaftAddComputerDialog({
    super.key,
    required this.commandsFor,
    this.installAndSetupFor,
    required this.cancel,
    required this.done,
    this.connected,
    this.alreadyAttached,
    this.alreadyDone,
    this.detectedRuntimes,
    this.setupNotice,
    this.setupOutcome,
    this.setupReview,
    this.setupReviewTitle,
    this.setupReviewBusy = false,
  });

  /// Web `alreadyAttached`: the command ran on a Computer already connected to
  /// this server. Shows the success banner and Done in place of the waiting step.
  final RaftAddComputerAlreadyAttached? alreadyAttached;

  /// Closes after that Done (opens the attached Computer when known).
  final Future<void> Function()? alreadyDone;

  /// Web `machine.detail.detectedRuntimes` row on the connected step (the
  /// runtime chips of the connected Computer); null or empty hides it.
  final Widget? detectedRuntimes;

  /// A setup warning above the next command, or the pending linked request
  /// that takes the command's place while the computer is being reviewed.
  final Widget? setupNotice;
  final Widget? setupOutcome;
  final Widget? setupReview;
  final String? setupReviewTitle;
  final bool setupReviewBusy;

  /// (install, setup) for macOS/Linux or Windows; null without a slug.
  final (String, String)? Function(bool windows) commandsFor;

  /// mac/Linux production one-paste install + setup (Web
  /// `ComputerCommands.installAndSetup`); null keeps the two steps.
  final String? Function(bool windows)? installAndSetupFor;

  /// Leaves the flow before a computer connected (Cancel, Escape, back).
  final Future<void> Function() cancel;

  /// Names the connected Computer and closes.
  final Future<void> Function(String name) done;

  /// The registered Computer once it is online (switches to the last step).
  final RaftAddComputerConnection? connected;

  /// Web `Modal`: `bg-layer-backdrop`, not dismissed by the backdrop;
  /// `narrow="sheet"` on phone.
  static Future<void> show(BuildContext context, WidgetBuilder builder) {
    return showRaftForm<void>(
      context,
      builder: builder,
      dismissible: false,
      dragDismissible: false,
      guardUnsaved: false,
      dialogMaxWidth: 512,
    );
  }

  /// The same backdrop painted inline (fixture captures of the open modal).
  static Widget backdrop(BuildContext context, Widget dialog) {
    return RaftDialogBackdrop(child: dialog);
  }

  @override
  State<RaftAddComputerDialog> createState() => _RaftAddComputerDialogState();
}

/// Web `WAITING_HINT_DELAY_MS`: how long "waiting for computer" runs before the
/// dialog points at the terminal (the browser cannot see a failed install).
const raftAddComputerWaitingHintDelay = Duration(seconds: 45);

class _RaftAddComputerDialogState extends State<RaftAddComputerDialog> {
  bool waitingStalled = false;
  final stalledTimer = RaftIdleTimer(yieldToAnimation: false);
  bool confirmedComputerMatch = false, saving = false;
  bool nameEdited = false;
  // ignore: raft_lints/avoid_imperative_notice_state -- Cleared when the next register attempt starts; the dialog state is dropped when it closes.
  String error = '';
  String platform = 'mac-linux';
  final name = TextEditingController();

  bool get connectedStep => widget.connected != null;
  bool get canFinish =>
      connectedStep &&
      !widget.connected!.loadingDetails &&
      !(widget.connected!.requiresConfirmation && !confirmedComputerMatch);

  @override
  void initState() {
    super.initState();
    name.text = widget.connected?.hostname ?? '';
    stalledTimer.start(raftAddComputerWaitingHintDelay, () {
      if (mounted) setState(() => waitingStalled = true);
    });
  }

  @override
  void didUpdateWidget(RaftAddComputerDialog old) {
    super.didUpdateWidget(old);
    if (old.connected == null && widget.connected != null) {
      confirmedComputerMatch = false;
    }
    if (!nameEdited && old.connected?.hostname != widget.connected?.hostname) {
      name.text = widget.connected?.hostname ?? '';
    }
  }

  @override
  void dispose() {
    stalledTimer.cancel();
    name.dispose();
    super.dispose();
  }

  Future<void> cancel() async {
    if (saving) return;
    setState(() {
      saving = true;
      error = '';
    });
    try {
      await widget.cancel();
      if (mounted) Navigator.of(context).pop();
    } catch (failure) {
      if (mounted) {
        setState(
          () => error = RaftErrorScope.of(context)(
            failure,
            fallback: 'Could not finish computer setup.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> alreadyAttachedDone() async {
    if (saving) return;
    setState(() {
      saving = true;
      error = '';
    });
    try {
      await (widget.alreadyDone ?? widget.cancel)();
      if (mounted) Navigator.of(context).pop();
    } catch (failure) {
      if (mounted) {
        setState(
          () => error = RaftErrorScope.of(context)(
            failure,
            fallback: 'Could not finish computer setup.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> done() async {
    if (!canFinish || saving) return;
    setState(() {
      saving = true;
      error = '';
    });
    try {
      await widget.done(name.text.trim());
      if (mounted) Navigator.of(context).pop();
    } catch (failure) {
      if (mounted) {
        setState(
          () => error = RaftErrorScope.of(context)(
            failure,
            fallback: 'Could not finish computer setup.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  String _computerOsLabel(String? os) {
    final raw = (os ?? '').trim();
    return switch (raw.toLowerCase()) {
      'darwin' || 'macos' => 'macOS',
      'linux' => 'Linux',
      'windows' || 'win32' => 'Windows',
      '' => raftText(context, 'Unknown OS'),
      _ => raw,
    };
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final sheet = RaftFormFrame.sheetOf(context);
    final framed = RaftFormFrame.framedOf(context);
    final review = widget.setupReview;
    final attached = widget.alreadyAttached;
    final title = connectedStep || attached != null
        ? 'Computer connected'
        : review == null
        ? 'Connect computer'
        : widget.setupReviewTitle ?? 'Connect computer';
    // Escape and the system back gesture leave through the same path as the
    // X: `cancel` releases an unconnected registration, `done` names the
    // connected Computer.
    void leave() {
      if (!saving && !widget.setupReviewBusy) {
        unawaited(canFinish ? done() : cancel());
      }
    }

    final commitButton = connectedStep
        ? RaftButton(
            label: saving ? 'Saving...' : 'Done',
            uiVariant: RaftButtonVariant.primary,
            uiSize: sheet ? RaftButtonSize.md : RaftButtonSize.lg,
            disabled: saving || !canFinish,
            onPressed: done,
          )
        : attached != null
        ? RaftButton(
            label: saving ? 'Saving...' : 'Done',
            uiVariant: RaftButtonVariant.primary,
            uiSize: sheet ? RaftButtonSize.md : RaftButtonSize.lg,
            disabled: saving,
            onPressed: alreadyAttachedDone,
          )
        : RaftButton(
            label: 'Done',
            uiVariant: RaftButtonVariant.primary,
            uiSize: sheet ? RaftButtonSize.md : RaftButtonSize.lg,
            disabled: true,
          );

    final dialog = RaftDialog.card(
      key: const ValueKey('computer-dialog'),
      title: title,
      // Card `max-w-lg p-6`.
      maxWidth: 512,
      onClose: leave,
      sheetCommit: review == null ? commitButton : null,
      child: connectedStep
          ? _connectedStep(t, sheet: sheet, commitButton: commitButton)
          : attached != null
          ? _alreadyAttachedStep(attached, commitButton: commitButton)
          : review ?? _waitingStep(t, sheet: sheet, commitButton: commitButton),
    );

    return RaftDismissScope(
      onDismiss: leave,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) leave();
        },
        child: framed
            ? dialog
            : Center(
                child: Material(
                  type: MaterialType.transparency,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: dialog,
                  ),
                ),
              ),
      ),
    );
  }

  List<Widget> _errorBanner() => [
    if (error.isNotEmpty) ...[
      // Web `<Banner intent="warning" className="mb-4 font-bold">`.
      RaftBanner(
        description: raftText(context, error),
        descriptionWeight: FontWeight.w700,
      ),
      const SizedBox(height: 16),
    ],
  ];

  /// Web `add-machine-already-attached`: the success banner and Done.
  Widget _alreadyAttachedStep(
    RaftAddComputerAlreadyAttached attached, {
    required Widget commitButton,
  }) {
    final name = attached.machineName;
    return Column(
      key: const ValueKey('add-computer-already-attached'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RaftBanner(
          status: RaftBannerRecipeStatus.success,
          title: raftText(context, 'Already connected'),
          description: name == null
              ? raftText(
                  context,
                  'The Computer you ran the command on is already connected to this server.',
                )
              : raftFormat(
                  context,
                  'The Computer you ran the command on is already connected to this server: {name}',
                  {'name': name},
                ),
        ),
        if (!RaftFormFrame.sheetOf(context)) ...[
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [commitButton],
          ),
        ],
      ],
    );
  }

  Widget _waitingStep(
    RaftTokens t, {
    required bool sheet,
    required Widget commitButton,
  }) {
    return Column(
      key: const ValueKey('add-computer-waiting'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ..._errorBanner(),
        if (widget.setupNotice case final notice?) ...[
          notice,
          const SizedBox(height: 12),
        ],
        // `machine.add.ownComputerHint`: any machine of the person's own, a
        // cloud server too.
        Text(
          raftText(
            context,
            'A laptop, a desktop or a cloud server (VPS): run this command on it.',
          ),
          key: const ValueKey('add-machine-own-computer-hint'),
          style: RaftTypography.body(
            t,
            size: 14,
            line: 20,
            color: t.colors['foreground-muted'],
          ),
        ),
        const SizedBox(height: 8),
        RaftComputerCommandGuide(
          platform: platform,
          onPlatform: (v) => setState(() => platform = v),
          commands: widget.commandsFor(platform == 'windows'),
          installAndSetup: widget.installAndSetupFor?.call(
            platform == 'windows',
          ),
        ),
        if (widget.setupOutcome case final outcome?) ...[
          const SizedBox(height: 12),
          outcome,
        ],
        const SizedBox(height: 16),
        RaftBanner(
          status: RaftBannerRecipeStatus.info,
          description: 'Waiting for computer to connect...',
          // `<span className="font-bold text-foreground-strong">` after a
          // `<Status variant="warning" pulse />` dot.
          descriptionWeight: FontWeight.w700,
          // Web v1.24: a Spinner takes the icon's place.
          leading: const RaftSpinner(size: 16),
        ),
        if (waitingStalled) ...[
          const SizedBox(height: 8),
          // `-mt-2 mb-4 text-footnote text-foreground-muted`.
          Text(
            raftText(
              context,
              'Still waiting? Check the terminal where you ran the command. If it says Raft Computer is already running, or the install failed, use "Already have Raft Computer on this machine?" above.',
            ),
            key: const ValueKey('add-computer-still-waiting'),
            style: RaftTypography.body(
              t,
              size: 12,
              line: 20,
              color: raftPanelInk(t, .6, t.colors['foreground-muted']!),
            ),
          ),
        ],
        if (!sheet) ...[
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              RaftButton(
                label: saving ? 'Canceling...' : 'Cancel',
                uiVariant: RaftButtonVariant.ghost,
                uiSize: RaftButtonSize.lg,
                disabled: saving,
                onPressed: cancel,
              ),
              const SizedBox(width: 12),
              commitButton,
            ],
          ),
        ],
      ],
    );
  }

  Widget _connectedStep(
    RaftTokens t, {
    required bool sheet,
    required Widget commitButton,
  }) {
    final m = widget.connected;
    final osLabel = _computerOsLabel(m!.os);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ..._errorBanner(),
        if (m.loadingDetails)
          const RaftBanner(
            key: ValueKey('add-computer-details-loading'),
            status: RaftBannerRecipeStatus.info,
            description: 'Loading computer details...',
          )
        else
          RaftBanner(
            status: RaftBannerRecipeStatus.success,
            live: false,
            glyph: RaftGlyph.circleCheck,
            title: 'Computer connected successfully!',
            description: '${m.hostname} — $osLabel',
            descriptionBuilder: (style) => ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (style.fontSize ?? 14) * (style.height ?? 1.5),
              ),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  '${m.hostname} — $osLabel',
                  style: style.merge(
                    t.scale(
                      RaftTypeScale.monoMeta,
                      mono: true,
                      color: style.color,
                    ),
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 16),
        RaftProductFormField(
          label: 'Computer name',
          child: RaftRecipeInput(
            controller: name,
            placeholder: m.hostname.trim().isEmpty
                ? 'Computer name'
                : m.hostname,
            autofocus: true,
            enabled: !saving,
            onChanged: (_) => nameEdited = true,
          ),
        ),
        const SizedBox(height: 16),
        if (widget.detectedRuntimes case final runtimes?) ...[
          RaftKeyValueRow.child(label: 'Detected runtimes', child: runtimes),
          const SizedBox(height: 16),
        ],
        if (m.requiresConfirmation) ...[
          _confirmComputer(t, m),
          const SizedBox(height: 16),
        ],
        if (!sheet)
          Align(alignment: Alignment.centerRight, child: commitButton),
      ],
    );
  }

  Widget _confirmComputer(RaftTokens t, RaftAddComputerConnection computer) {
    final label = raftFormat(
      context,
      'This is the computer I just set up{hostname}.',
      {'hostname': computer.hostname.isEmpty ? '' : ' (${computer.hostname})'},
    );
    final controlRadius = t.size('radius.control', fallback: 6);
    void change(bool value) => setState(() => confirmedComputerMatch = value);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => change(!confirmedComputerMatch),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: t.colors['layer-card'],
          borderRadius: BorderRadius.all(Radius.circular(controlRadius)),
          border: Border.all(
            color: t.colors['line-strong']!,
            width: raftControlBorderPx(context, 1.5),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RaftCheckbox(
              key: const ValueKey('add-computer-confirm-match'),
              value: confirmedComputerMatch,
              onChanged: change,
              semanticLabel: label,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: t.scale(
                  RaftTypeScale.callout,
                  weight: FontWeight.w600,
                  color: t.ui.foreground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ComputerCommandGuide.tsx: "Connect command" header with the platform
/// segmented control, the platform description, and the install / setup
/// [RaftCopyableCode] rows. [commands] is (install, setup) of the selected
/// platform; null renders the "generate a fresh command" notice.
class RaftComputerCommandGuide extends StatefulWidget {
  const RaftComputerCommandGuide({
    super.key,
    required this.platform,
    required this.onPlatform,
    required this.commands,
    this.installAndSetup,
  });
  final String platform;
  final ValueChanged<String> onPlatform;
  final (String, String)? commands;

  /// When set on macOS / Linux, the guide shows this single install-then-setup
  /// command instead of the separate install and setup steps.
  final String? installAndSetup;

  @override
  State<RaftComputerCommandGuide> createState() =>
      _RaftComputerCommandGuideState();
}

class _RaftComputerCommandGuideState extends State<RaftComputerCommandGuide> {
  /// The "Already have Raft Computer on this machine?" disclosure: the
  /// one-line command installs first and only connects if that succeeds, so a
  /// machine that already runs it could never get past "waiting" without the
  /// connect-only command (Web bug-triage task #22).
  bool showConnectOnly = false;

  String get platform => widget.platform;
  String? get installAndSetup => widget.installAndSetup;

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, box) => _build(context, box.maxWidth));

  Widget _build(BuildContext context, double available) {
    final t = RaftTokens.of(context);
    final c = widget.commands;
    final windows = platform == 'windows';
    // Tailwind `sm` (640px viewport); a guide in a host too narrow for the
    // heading beside the platform control stacks them instead of overflowing.
    // The 0.7.0 segmented control is wider (12px item padding, 14px semibold),
    // so the guide stacks earlier.
    const stackBelow = 560;
    final narrow =
        MediaQuery.sizeOf(context).width < 640 || available < stackBelow;
    final heading = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        RaftIcon(
          RaftGlyph.terminal,
          size: 16,
          color: t.colors['foreground-strong'],
        ),
        const SizedBox(width: 8),
        const Flexible(child: RaftSectionEyebrow('Connect command')),
      ],
    );
    final note = t.scale(
      RaftTypeScale.footnote,
      color: t.colors['foreground-muted'],
    );
    final label = t.scale(
      RaftTypeScale.footnote,
      weight: FontWeight.w600,
      color: t.colors['foreground'],
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header: `flex-col items-start gap-2 sm:flex-row sm:items-center
        // sm:justify-between`.
        Flex(
          direction: narrow ? Axis.vertical : Axis.horizontal,
          crossAxisAlignment: narrow
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: [
            if (narrow) heading else Expanded(child: heading),
            SizedBox(width: narrow ? 0 : 12, height: narrow ? 8 : 0),
            RaftSegmentedControl<String>(
              value: platform,
              onChanged: widget.onPlatform,
              items: const [
                RaftSegmentedOption(value: 'mac-linux', label: 'macOS / Linux'),
                RaftSegmentedOption(value: 'windows', label: 'Windows x64'),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          windows
              ? 'Install Raft Computer from PowerShell, then connect this Windows x64 computer to the server.'
              : 'Install the Raft Computer CLI on this macOS or Linux machine, then connect it to this server.',
          style: note,
        ),
        const SizedBox(height: 12),
        if (windows) ...[
          Row(
            children: [
              Text(
                'RAFT COMPUTER · WINDOWS X64',
                style: label.copyWith(letterSpacing: .3),
              ),
              const SizedBox(width: 8),
              const RaftRecipeBadge(
                'Experimental',
                variant: RaftBadgeRecipeVariant.warning,
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        if (c != null && !windows && installAndSetup != null) ...[
          // One displayed step: no step label, and the generic CLI copy label.
          RaftCopyableCode(
            installAndSetup!,
            copyLabel: 'Copy Computer CLI command',
          ),
          const SizedBox(height: 8),
          RaftUnderlineTextButton(
            key: const ValueKey('computer-command-already-installed'),
            label: raftText(
              context,
              'Already have Raft Computer on this machine?',
            ),
            style: RaftTypography.body(
              t,
              size: 12,
              line: 16,
              weight: FontWeight.w600,
              color: t.colors['foreground'],
            ),
            onPressed: () => setState(() => showConnectOnly = !showConnectOnly),
          ),
          if (showConnectOnly) ...[
            const SizedBox(height: 8),
            Column(
              key: const ValueKey('computer-command-connect-only'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  raftText(
                    context,
                    'Skip the install and only connect it to this server. If raft-computer is not found, run it as ~/.local/bin/raft-computer.',
                  ),
                  style: note,
                ),
                const SizedBox(height: 8),
                RaftCopyableCode(c.$2, copyLabel: 'Copy 2. setup command'),
              ],
            ),
          ],
        ] else if (c != null)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('1. Install', style: label),
              const SizedBox(height: 4),
              RaftCopyableCode(c.$1, copyLabel: 'Copy 1. install command'),
              const SizedBox(height: 12),
              Text('2. Setup', style: label),
              const SizedBox(height: 4),
              RaftCopyableCode(c.$2, copyLabel: 'Copy 2. setup command'),
            ],
          ),
      ],
    );
  }
}
