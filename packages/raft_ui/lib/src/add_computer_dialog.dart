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

class RaftAddComputerDialog extends StatefulWidget {
  const RaftAddComputerDialog({
    super.key,
    required this.commandsFor,
    this.installAndSetupFor,
    required this.cancel,
    required this.done,
    this.connected,
    this.detectedRuntimes,
  });

  final Widget? detectedRuntimes;

  final (String, String)? Function(bool windows) commandsFor;

  final String? Function(bool windows)? installAndSetupFor;

  final Future<void> Function() cancel;

  final Future<void> Function(String name) done;

  final RaftAddComputerConnection? connected;

  static Future<void> show(BuildContext context, WidgetBuilder builder) {
    return showRaftDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: builder,
    );
  }

  static Widget backdrop(BuildContext context, Widget dialog) {
    return RaftDialogBackdrop(child: dialog);
  }

  @override
  State<RaftAddComputerDialog> createState() => _RaftAddComputerDialogState();
}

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

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final title = connectedStep ? 'Computer connected' : 'Connect computer';
    void leave() {
      if (!saving) unawaited(canFinish ? done() : cancel());
    }

    return RaftDismissScope(
      onDismiss: leave,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) leave();
        },
        child: Center(
          child: Material(
            type: MaterialType.transparency,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: RaftDialog.card(
                key: const ValueKey('computer-dialog'),
                title: title,
                maxWidth: 512,
                onClose: leave,
                child: connectedStep ? _connectedStep(t) : _waitingStep(t),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _errorBanner() => [
    if (error.isNotEmpty) ...[
      RaftBanner(
        description: raftText(context, error),
        descriptionWeight: FontWeight.w700,
      ),
      const SizedBox(height: 16),
    ],
  ];

  Widget _waitingStep(RaftTokens t) {
    return Column(
      key: const ValueKey('add-computer-waiting'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ..._errorBanner(),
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
        const SizedBox(height: 16),
        RaftBanner(
          status: RaftBannerRecipeStatus.info,
          description: 'Waiting for computer to connect...',
          descriptionWeight: FontWeight.w700,
          leading: const RaftSpinner(size: 16),
        ),
        if (waitingStalled) ...[
          const SizedBox(height: 8),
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
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            RaftRecipeButton(
              label: saving ? 'Canceling...' : 'Cancel',
              variant: RaftButtonRecipeVariant.outline,
              size: RaftButtonRecipeSize.md,
              disabled: saving,
              onPressed: cancel,
            ),
            const SizedBox(width: 12),
            const RaftRecipeButton(
              label: 'Done',
              variant: RaftButtonRecipeVariant.success,
              size: RaftButtonRecipeSize.md,
              disabled: true,
            ),
          ],
        ),
      ],
    );
  }

  Widget _connectedStep(RaftTokens t) {
    final m = widget.connected;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ..._errorBanner(),
        if (m!.loadingDetails)
          const RaftBanner(
            key: ValueKey('add-computer-details-loading'),
            status: RaftBannerRecipeStatus.info,
            description: 'Loading computer details...',
          )
        else
          RaftBanner(
            status: RaftBannerRecipeStatus.success,
            title: 'Computer connected successfully!',
            description: '${m.hostname} — ${m.os}',
          ),
        const SizedBox(height: 16),
        RaftRecipeInput(
          controller: name,
          placeholder: m.hostname.trim().isEmpty ? 'Computer name' : m.hostname,
          autofocus: true,
          enabled: !saving,
          onChanged: (_) => nameEdited = true,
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
        Align(
          alignment: Alignment.centerRight,
          child: RaftRecipeButton(
            label: saving ? 'Saving...' : 'Done',
            variant: RaftButtonRecipeVariant.success,
            size: RaftButtonRecipeSize.md,
            disabled: saving || !canFinish,
            onPressed: done,
          ),
        ),
      ],
    );
  }

  Widget _confirmComputer(RaftTokens t, RaftAddComputerConnection computer) {
    final label = raftFormat(
      context,
      'This is the computer I just set up{hostname}.',
      {'hostname': computer.hostname.isEmpty ? '' : ' (${computer.hostname})'},
    );
    void change(bool value) => setState(() => confirmedComputerMatch = value);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => change(!confirmedComputerMatch),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: t.colors['layer-panel'],
          border: Border.all(color: t.colors['line-muted']!, width: 2),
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
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: RaftTypography.body(
                  t,
                  size: 14,
                  line: 20,
                  weight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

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

  final String? installAndSetup;

  @override
  State<RaftComputerCommandGuide> createState() =>
      _RaftComputerCommandGuideState();
}

class _RaftComputerCommandGuideState extends State<RaftComputerCommandGuide> {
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
    final note = RaftTypography.body(
      t,
      size: 12,
      line: 20,
      color: t.colors['foreground-muted'],
    );
    final label = RaftTypography.body(
      t,
      size: 12,
      line: 16,
      weight: FontWeight.w700,
      color: t.colors['foreground-muted'],
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
              : 'Install the Raft Computer CLI on this macOS or Linux computer, then connect it to this server.',
          style: note,
        ),
        const SizedBox(height: 8),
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
