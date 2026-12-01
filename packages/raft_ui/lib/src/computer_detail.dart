import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;

import '../raft_ui.dart';

enum RaftComputerVersionKind { unknown, cannotCheck, current, outdated }

enum RaftComputerServiceKind {
  reading,
  cannotCheck,
  upToDate,
  upgrading,
  oneClick,
  commands,
  reinstall,
  managedByDesktop,
  manualUpgrade,
}

enum RaftComputerUpgradeLink { none, reconnecting, overdue }

enum RaftComputerUpgradeOutcome {
  none,
  failed,
  noResponse,
  noResponseOldComputer,
  refusedUnknown,
}

enum RaftComputerBulk { start, stop, restart, session, full }

class RaftUpgradeFailureHint {
  const RaftUpgradeFailureHint({
    required this.unsafeKillMode,
    this.unit,
    this.scope,
    this.killMode,
  });

  final bool unsafeKillMode;
  final String? unit, scope, killMode;
}

class RaftComputerService {
  const RaftComputerService({
    required this.kind,
    required this.sentence,
    this.version,
    this.webUpgradeOn = false,
    this.outcome = RaftComputerUpgradeOutcome.none,
    this.installLines = const [],
    this.failureHint,
    this.recommendRepair = false,
  });

  final RaftComputerServiceKind kind;
  final RaftUpgradeFailureHint? failureHint;
  final bool recommendRepair, webUpgradeOn;
  final List<RaftComputerInstallLine> installLines;
  final String sentence;
  final String? version;
  final RaftComputerUpgradeOutcome outcome;
}

class RaftComputerAgent {
  const RaftComputerAgent({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.activity,
    required this.activityText,
    this.avatarUrl,
  });

  final String id, name, subtitle, activity, activityText;
  final String? avatarUrl;
  bool get online => activity != 'offline';
}

class RaftComputerCreator {
  const RaftComputerCreator({
    required this.name,
    required this.handle,
    this.avatarUrl,
  });

  final String name, handle;
  final String? avatarUrl;
}

class RaftComputerCommandSet {
  const RaftComputerCommandSet({
    required this.install,
    required this.setup,
    required this.status,
    required this.doctor,
    required this.restart,
    required this.restartService,
  });

  final String install, setup, status, doctor, restart, restartService;
}

class RaftComputerWorkspace {
  const RaftComputerWorkspace({
    required this.directoryName,
    required this.label,
    required this.status,
    required this.sizeLabel,
    required this.filesLabel,
    this.modifiedLabel,
    this.displayPath,
  });

  final String directoryName, label, status, sizeLabel, filesLabel;
  final String? modifiedLabel, displayPath;
  String get location => displayPath ?? '~/.slock/agents/$directoryName/';
}

class RaftComputerDetailData {
  const RaftComputerDetailData({
    required this.id,
    required this.name,
    required this.online,
    required this.isComputer,
    required this.slug,
    required this.runtimes,
    required this.createdLabel,
    required this.agents,
    required this.canManage,
    this.description,
    this.hostname,
    this.os,
    this.windows = false,
    this.computerVersion,
    this.versionKind = RaftComputerVersionKind.unknown,
    this.availableVersion,
    this.creator,
    this.owner,
    this.diskLowTitle,
    this.commands,
    this.service,
    this.upgradeLink = RaftComputerUpgradeLink.none,
    this.upgradeVersion = '',
    this.requestOutcome = RaftComputerUpgradeOutcome.none,
    this.highlightedAgentIds = const {},
    this.runtimeDetection,
    this.canRescanRuntimes = false,
    this.releaseNotes,
    this.versionNotice,
    this.deviceGlyph = RaftGlyph.monitor,
    this.restartProgress,
    this.restartShared = false,
  });

  final String id, name, slug, createdLabel, upgradeVersion;
  final ({bool done, String? error})? restartProgress;
  final bool online,
      isComputer,
      windows,
      canManage,
      canRescanRuntimes,
      restartShared;
  final RaftGlyph deviceGlyph;
  final RaftComputerVersionNoticeData? versionNotice;
  final RaftRuntimeDetection? runtimeDetection;
  final RaftComputerReleaseNotes? releaseNotes;
  final RaftComputerUpgradeLink upgradeLink;
  final RaftComputerUpgradeOutcome requestOutcome;
  final String? description,
      hostname,
      os,
      computerVersion,
      availableVersion,
      diskLowTitle;
  final RaftComputerVersionKind versionKind;
  final List<(String, bool)> runtimes;
  final RaftComputerCreator? creator;
  final RaftComputerOwner? owner;
  final List<RaftComputerAgent> agents;
  final RaftComputerCommandSet? commands;
  final RaftComputerService? service;
  final Set<String> highlightedAgentIds;
}

class RaftComputerActionError extends RaftUserError {
  const RaftComputerActionError(super.message);
}

class RaftComputerDetailActions {
  const RaftComputerDetailActions({
    required this.rename,
    required this.describe,
    required this.scanWorkspaces,
    required this.deleteWorkspace,
    required this.restart,
    required this.deleteComputer,
    required this.bulk,
    this.upgrade,
    this.openAgent,
    this.createAgent,
    this.runtimeChip,
    this.runtimeChips,
    this.changeModel,
    this.rescanRuntimes,
    this.openCreator,
    this.openOwner,
    this.transferOwner,
    this.makeMine,
    this.confirmDelete,
    this.openInstallGuide,
    this.confirmRestart,
    this.confirmUpgrade,
  });

  final Future<bool> Function()? confirmRestart;
  final Future<bool> Function(String version)? confirmUpgrade;
  final VoidCallback? openInstallGuide, createAgent, openCreator, openOwner;
  final VoidCallback? transferOwner;
  final Future<void> Function()? confirmDelete, rescanRuntimes, makeMine;
  final Future<void> Function(String name) rename;
  final Future<void> Function(String? description) describe;
  final Future<List<RaftComputerWorkspace>> Function() scanWorkspaces;
  final Future<void> Function(String directoryName) deleteWorkspace;
  final Future<void> Function() restart, deleteComputer;
  final Future<void> Function(String version)? upgrade;
  final Future<int> Function(RaftComputerBulk mode, List<String> agentIds) bulk;
  final ValueChanged<String>? openAgent;
  final Widget? Function(int index)? runtimeChip;
  final Widget Function()? runtimeChips;
  final Future<bool> Function(List<String> agentIds)? changeModel;
}

Color computerPanelRule(RaftTokens t) => raftPanelRuleColor(t);

TextStyle _body(
  RaftTokens t, {
  double size = 14,
  double line = 20,
  Color? color,
  FontWeight weight = FontWeight.w400,
  bool italic = false,
}) => raftCssText.merge(
  RaftTypography.body(
    t,
    size: size,
    line: line,
    color: color ?? t.strong,
    weight: weight,
  ).copyWith(fontStyle: italic ? FontStyle.italic : null),
);

TextStyle _bold(
  RaftTokens t, {
  double size = 14,
  double line = 20,
  Color? color,
}) => _body(t, size: size, line: line, color: color, weight: FontWeight.w700);

TextStyle _caption(RaftTokens t, {Color? color}) =>
    _body(t, size: 12, line: 16, color: color ?? t.muted);

TextStyle _boldCaption(RaftTokens t, {Color? color}) =>
    _bold(t, size: 12, line: 16, color: color);

TextStyle _note(RaftTokens t, {Color? color}) =>
    _body(t, size: 12, line: 20, color: color ?? t.muted);

TextStyle _mono(
  RaftTokens t, {
  double size = 12,
  double line = 16,
  Color? color,
  FontWeight? weight,
}) => raftCssText.merge(
  RaftTypography.mono(
    t,
    size: size,
    line: line,
    color: color ?? t.muted,
  ).copyWith(fontWeight: weight),
);

RaftCssText _ellipsis(String text, TextStyle style) => RaftCssText(
  text,
  maxLines: 1,
  overflow: TextOverflow.ellipsis,
  style: style,
);

RaftCssText _noteText(RaftTokens t, String text, {Key? key, Color? color}) =>
    RaftCssText(
      text,
      key: key,
      style: _note(t, color: color),
    );

RaftCssText _emptyText(
  RaftTokens t,
  String text, {
  double size = 14,
  double line = 20,
}) => RaftCssText(
  text,
  style: _body(t, size: size, line: line, color: t.muted, italic: true),
);

Column _col(
  List<Widget> children, {
  double spacing = 0,
  CrossAxisAlignment align = CrossAxisAlignment.stretch,
  Key? key,
}) => Column(
  key: key,
  crossAxisAlignment: align,
  mainAxisSize: MainAxisSize.min,
  spacing: spacing,
  children: children,
);

Widget _rule(
  RaftTokens t, {
  Key? key,
  required bool top,
  EdgeInsetsGeometry? padding,
  required Widget child,
}) => Container(
  key: key,
  padding: padding,
  decoration: BoxDecoration(
    border: top
        ? Border(top: BorderSide(color: computerPanelRule(t)))
        : Border(bottom: BorderSide(color: computerPanelRule(t))),
  ),
  child: child,
);

Widget _terminalEyebrow(RaftTokens t, String label) => Row(
  mainAxisSize: MainAxisSize.min,
  spacing: 8,
  children: [
    RaftIcon(RaftGlyph.terminal, size: 16, color: t.strong),
    Flexible(child: RaftSectionEyebrow(label)),
  ],
);

Widget _closeButton(BuildContext context, VoidCallback onPressed) {
  final label = raftText(context, 'Close');
  return RaftButton(
    key: const ValueKey('machine-panel-close'),
    glyph: RaftGlyph.x,
    tooltip: label,
    semanticLabel: label,
    tone: RaftButtonRecipeVariant.ghost,
    size: RaftButtonRecipeSize.iconMd,
    onPressed: onPressed,
  );
}

Widget _smallButton(
  BuildContext context,
  String label, {
  Key? key,
  RaftGlyph? glyph,
  RaftButtonRecipeVariant variant = RaftButtonRecipeVariant.outline,
  VoidCallback? onPressed,
  String? tooltip,
}) {
  final button = RaftRecipeButton(
    key: key,
    label: label,
    glyph: glyph,
    glyphSize: 12,
    variant: variant,
    size: RaftButtonRecipeSize.sm,
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    textStep: (12, 16),
    gap: 4,
    disabled: onPressed == null,
    onPressed: onPressed,
  );
  return tooltip == null
      ? button
      : RaftTooltip(message: raftText(context, tooltip), child: button);
}

Widget _actionButton(
  String label, {
  Key? key,
  RaftGlyph? glyph,
  RaftButtonRecipeVariant variant = RaftButtonRecipeVariant.outline,
  VoidCallback? onPressed,
  double horizontal = 12,
  RaftButtonRecipeSize? raftSize,
  String? tooltip,
}) {
  final sourceSize = raftSize != null;
  return RaftRecipeButton(
    key: key,
    label: label,
    glyph: glyph,
    glyphSize: sourceSize ? null : 14,
    variant: variant,
    size: raftSize ?? RaftButtonRecipeSize.sm,
    padding: sourceSize
        ? null
        : EdgeInsets.symmetric(horizontal: horizontal, vertical: 8),
    textStep: sourceSize ? null : (14, 20),
    gap: sourceSize ? null : 6,
    tooltip: tooltip,
    fontWeight: sourceSize ? null : FontWeight.w700,
    disabled: onPressed == null,
    onPressed: onPressed,
  );
}

Widget _commandGroup(RaftTokens t, String intro, List<String> commands) =>
    _col(spacing: 8, [
      _noteText(t, intro),
      for (final command in commands) RaftCopyableCode(command),
    ]);

class RaftComputerDetailView extends StatefulWidget {
  const RaftComputerDetailView({
    super.key,
    required this.data,
    required this.actions,
    this.onBack,
    this.onClose,
    this.backKey,
    this.headerKey,
    this.agentNotice,
  });

  final RaftComputerDetailData data;
  final RaftComputerDetailActions actions;
  final VoidCallback? onBack, onClose;
  final Key? backKey, headerKey;
  final Widget? agentNotice;

  @override
  State<RaftComputerDetailView> createState() => _RaftComputerDetailViewState();
}

class _RaftComputerDetailViewState extends State<RaftComputerDetailView> {
  RaftComputerDetailData get d => widget.data;
  bool get online => d.online;
  bool get upgrading =>
      !d.online &&
      d.isComputer &&
      d.upgradeLink == RaftComputerUpgradeLink.reconnecting;
  bool get isComputer => d.isComputer;

  bool editingName = false, savingName = false;
  // ignore: raft_lints/avoid_imperative_notice_state -- Cleared when name editing starts, the name is typed, a save starts or another computer is shown.
  String nameError = '';
  final nameField = TextEditingController();
  bool editingDescription = false, savingDescription = false;
  // ignore: raft_lints/avoid_imperative_notice_state -- Cleared when description editing starts, the text is typed, a save starts or another computer is shown.
  String descriptionError = '';
  final descriptionField = TextEditingController();

  bool selectionMode = false, changingModel = false;
  final selected = <String>{};
  RaftComputerBulk? bulkAction;
  // ignore: raft_lints/avoid_imperative_notice_state -- Cleared when a bulk action starts, selection is cancelled or another computer is shown.
  String bulkError = '';

  bool scanned = false, scanning = false, showRecoverySetup = false;
  List<RaftComputerWorkspace> workspaces = const [];
  bool? recoveryGuide;
  String? recoveryKey;

  ({bool done, String? error})? operation;
  Timer? operationTimer;
  RaftDialogRoute<bool>? confirmationRoute;

  void closeConfirmation() {
    final route = confirmationRoute;
    confirmationRoute = null;
    if (route?.isActive != true) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (route!.isActive) route.navigator?.removeRoute(route);
    });
  }

  @override
  void didUpdateWidget(RaftComputerDetailView old) {
    super.didUpdateWidget(old);
    if (old.data.id != d.id) {
      closeConfirmation();
      editingName = editingDescription = selectionMode = false;
      nameError = descriptionError = bulkError = '';
      bulkAction = null;
      changingModel = false;
      selected.clear();
      scanned = false;
      workspaces = const [];
      operation = null;
    }
    selected.removeWhere((id) => !d.agents.any((a) => a.id == id));
  }

  @override
  void dispose() {
    closeConfirmation();
    operationTimer?.cancel();
    nameField.dispose();
    descriptionField.dispose();
    super.dispose();
  }

  Future<void> _commitEdit(
    Future<void> Function() commit, {
    required VoidCallback onStart,
    required VoidCallback onDone,
    required VoidCallback onFail,
    required VoidCallback onFinally,
  }) async {
    final computerId = d.id;
    setState(onStart);
    try {
      await commit();
      if (mounted && d.id == computerId) setState(onDone);
    } catch (_) {
      if (mounted && d.id == computerId) setState(onFail);
    } finally {
      if (mounted) setState(onFinally);
    }
  }

  Future<void> saveName() async {
    final next = nameField.text.trim();
    if (next.isEmpty) {
      setState(() => nameError = 'Computer name is required');
      return;
    }
    if (next == d.name) {
      setState(() => editingName = false);
      return;
    }
    await _commitEdit(
      () => widget.actions.rename(next),
      onStart: () {
        nameError = '';
        savingName = true;
      },
      onDone: () => editingName = false,
      onFail: () => nameError = 'Failed to rename computer',
      onFinally: () => savingName = false,
    );
  }

  Future<void> saveDescription() async {
    final next = descriptionField.text.trim();
    if (next.length > 500) {
      setState(
        () => descriptionError = 'Description must be 500 characters or less',
      );
      return;
    }
    if (next == (d.description ?? '')) {
      setState(() => editingDescription = false);
      return;
    }
    await _commitEdit(
      () => widget.actions.describe(next.isEmpty ? null : next),
      onStart: () {
        descriptionError = '';
        savingDescription = true;
      },
      onDone: () => editingDescription = false,
      onFail: () => descriptionError = 'Failed to update description',
      onFinally: () => savingDescription = false,
    );
  }

  Future<void> scan() async {
    setState(() => scanning = true);
    try {
      final found = await widget.actions.scanWorkspaces();
      if (!mounted) return;
      setState(() {
        workspaces = found;
        scanned = true;
      });
    } catch (_) {
      if (mounted) setState(() => scanned = true);
    } finally {
      if (mounted) setState(() => scanning = false);
    }
  }

  Future<void> deleteWorkspace(RaftComputerWorkspace ws) async {
    final ok = await _confirm(
      title: 'Delete workspace',
      message:
          'Delete workspace for "${ws.label}"? This permanently removes all workspace files (MEMORY.md, notes/, etc.) from the computer.',
      confirmLabel: 'Delete workspace',
      cancelLabel: 'Keep Workspace',
    );
    if (ok != true) return;
    await widget.actions.deleteWorkspace(ws.directoryName);
    if (mounted) {
      setState(
        () => workspaces = [
          for (final e in workspaces)
            if (e.directoryName != ws.directoryName) e,
        ],
      );
    }
  }

  void _setTransientError(String message, int seconds) {
    setState(() => operation = (done: true, error: message));
    operationTimer = Timer(Duration(seconds: seconds), () {
      if (mounted) setState(() => operation = null);
    });
  }

  Future<void> restart() async {
    final confirm = widget.actions.confirmRestart;
    if (confirm != null && !await confirm()) return;
    if (!mounted) return;
    if (d.restartShared) {
      await widget.actions.restart();
      return;
    }
    operationTimer?.cancel();
    setState(() => operation = (done: false, error: null));
    try {
      await widget.actions.restart();
      operationTimer = Timer(const Duration(seconds: 60), () {
        if (mounted) {
          _setTransientError(
            'Restart timed out. Check that the Computer is online and retry.',
            3,
          );
        }
      });
    } catch (e) {
      if (!mounted) return;
      _setTransientError(
        RaftErrorScope.of(context)(
          e,
          fallback: 'Failed to request restart. The Computer must be online.',
        ),
        4,
      );
    }
  }

  Future<void> upgrade(String target) async {
    final confirm = widget.actions.confirmUpgrade;
    if (confirm != null && !await confirm(target)) return;
    if (!mounted) return;
    await widget.actions.upgrade?.call(target);
  }

  Future<void> deleteComputer() async {
    if (widget.actions.confirmDelete case final confirmDelete?) {
      await confirmDelete();
      return;
    }
    final count = d.agents.length;
    if (count > 0) {
      await _confirm(
        title: 'Cannot delete computer',
        message:
            'This computer has $count ${count == 1 ? 'agent' : 'agents'} assigned. Remove all agents before deleting the computer.',
        confirmLabel: 'Got It',
        variant: RaftButtonRecipeVariant.outline,
        showCancel: false,
      );
      return;
    }
    final computerId = d.id;
    final action = widget.actions.deleteComputer;
    await _confirm(
      title: 'Delete computer',
      message:
          'Delete "${d.name}"? Its connection to this server is removed and its agents can no longer use it.',
      confirmLabel: 'Delete computer',
      cancelLabel: 'Keep Computer',
      onConfirm: () async {
        if (mounted && d.id == computerId) await action();
      },
    );
  }

  Future<bool?> _confirm({
    required String title,
    required String message,
    required String confirmLabel,
    String cancelLabel = 'Cancel',
    RaftButtonRecipeVariant variant = RaftButtonRecipeVariant.danger,
    bool showCancel = true,
    Future<void> Function()? onConfirm,
  }) async {
    if (confirmationRoute?.isActive == true) return null;
    final navigator = Navigator.of(context, rootNavigator: true);
    final route = RaftDialogRoute<bool>(
      dismissible: false,
      capturedThemes: InheritedTheme.capture(
        from: context,
        to: navigator.context,
      ),
      builder: (_) => RaftConfirmDialog(
        surfaceKey: const ValueKey('computer-dialog'),
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        confirmVariant: variant,
        showCancel: showCancel,
        onConfirm: onConfirm,
      ),
    );
    confirmationRoute = route;
    try {
      return await navigator.push(route);
    } finally {
      if (identical(confirmationRoute, route)) confirmationRoute = null;
    }
  }

  Future<void> runBulk(RaftComputerBulk action) async {
    final chosen = d.agents.where((a) => selected.contains(a.id)).toList();
    final targets = switch (action) {
      RaftComputerBulk.start => chosen.where((a) => !a.online).toList(),
      RaftComputerBulk.stop => chosen.where((a) => a.online).toList(),
      _ => chosen,
    };
    if (targets.isEmpty) return;
    final computerId = d.id;
    setState(() {
      bulkAction = action;
      bulkError = '';
    });
    final failed = await widget.actions.bulk(action, [
      for (final a in targets) a.id,
    ]);
    if (!mounted || d.id != computerId) return;
    setState(() {
      bulkAction = null;
      if (failed > 0) {
        bulkError = raftFormat(
          context,
          targets.length == 1
              ? '{failed} of {total} agent action failed. Try again or open an agent for details.'
              : '{failed} of {total} agent actions failed. Try again or open an agent for details.',
          {'failed': failed, 'total': targets.length},
        );
      } else {
        selectionMode = false;
        selected.clear();
      }
    });
  }

  Future<void> showStopConfirm() async {
    final count = d.agents
        .where((a) => selected.contains(a.id) && a.online)
        .length;
    final ok = await RaftConfirmDialog.show(
      context,
      RaftConfirmDialog(
        surfaceKey: const ValueKey('computer-dialog'),
        title: 'Stop agents',
        message:
            'Stop $count selected online ${count == 1 ? 'agent' : 'agents'}? They will stop processing messages.',
        confirmLabel: 'Stop agents',
        cancelLabel: 'Keep Working',
        confirmVariant: RaftButtonRecipeVariant.warning,
      ),
    );
    if (ok == true) await runBulk(RaftComputerBulk.stop);
  }

  Future<void> showResetOptions() async {
    final count = selected.length;
    var mode = RaftComputerBulk.restart;
    final chosen = await showRaftDialog<RaftComputerBulk>(
      context: context,
      barrierDismissible: false,
      builder: (_) => RaftDismissScope(
        child: StatefulBuilder(
          builder: (context, setDialogState) {
            final t = RaftTokens.of(context);
            final options = [
              (
                RaftComputerBulk.restart,
                'Restart',
                'Stop and restart the selected agents. Runtime sessions and workspace files are preserved.',
                t.colors['info-soft']!,
              ),
              (
                RaftComputerBulk.session,
                'Reset session & restart',
                'Clear runtime sessions and restart the selected agents. Workspace files are preserved.',
                t.colors['warning-soft']!,
              ),
              (
                RaftComputerBulk.full,
                'Full reset & restart',
                'Clear runtime sessions, delete workspace files, and restart the selected agents.',
                t.colors['danger-soft']!,
              ),
            ];
            // ignore: raft_lints/avoid_render_where_without_or_else -- `options` is a fixed list holding every mode the state can take.
            final current = options.firstWhere((o) => o.$1 == mode);
            return Center(
              child: Material(
                type: MaterialType.transparency,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: RaftDialog.card(
                    key: const ValueKey('computer-dialog'),
                    title: raftFormat(
                      context,
                      count == 1
                          ? 'Restart or reset {count} Agent'
                          : 'Restart or reset {count} Agents',
                      {'count': count},
                    ),
                    onClose: () => Navigator.of(context).pop(),
                    child: _col([
                      _col(spacing: 12, [
                        for (final (value, label, description, tint) in options)
                          RaftOptionCard(
                            selected: mode == value,
                            selectedFill: tint,
                            onPressed: () => setDialogState(() => mode = value),
                            child: _col(
                              align: CrossAxisAlignment.start,
                              spacing: 4,
                              [
                                RaftCssText(label, style: _bold(t)),
                                RaftCssText(description, style: _caption(t)),
                              ],
                            ),
                          ),
                      ]),
                      if (mode == RaftComputerBulk.full) ...[
                        const SizedBox(height: 12),
                        const RaftBanner(
                          size: RaftBannerRecipeSize.sm,
                          description: 'Full reset permanently deletes workspace files including MEMORY.md and notes/. This cannot be undone.',
                        ),
                      ],
                      const SizedBox(height: 20),
                      OverflowBar(
                        alignment: MainAxisAlignment.end,
                        spacing: RaftSpace.x2,
                        overflowSpacing: RaftSpace.x2,
                        children: [
                          _actionButton(
                            'Cancel',
                            variant: RaftButtonRecipeVariant.ghost,
                            raftSize: RaftButtonRecipeSize.lg,
                            horizontal: 16,
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                          _actionButton(
                            current.$2,
                            raftSize: RaftButtonRecipeSize.lg,
                            variant: mode == RaftComputerBulk.full
                                ? RaftButtonRecipeVariant.danger
                                : RaftButtonRecipeVariant.warning,
                            glyph: RaftGlyph.rotateCcw,
                            horizontal: 16,
                            onPressed: () => Navigator.of(context).pop(mode),
                          ),
                        ],
                      ),
                    ]),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
    if (chosen != null) await runBulk(chosen);
  }

  Widget _commandRichText(
    RaftTokens t,
    String template, {
    Key? key,
    TextStyle? style,
  }) {
    final parts = template.split('{command}');
    return RaftCssText.rich(
      TextSpan(
        children: [
          TextSpan(text: parts.first),
          TextSpan(
            text: d.commands?.status ?? 'raft-computer status',
            style: _mono(t, line: 20),
          ),
          if (parts.length > 1) TextSpan(text: parts.last),
        ],
      ),
      key: key,
      style: style ?? _note(t),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final manage = d.canManage;
    return RaftPanelTextScope(
      child: Column(
        key: const ValueKey('computer-detail-panel'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(context, t),
          Expanded(
            child: ColoredBox(
              color: t.panel,
              child: SingleChildScrollView(
                key: const Key('fleet-detail'),
                padding: raftScrollPadding(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _identity(t),
                    if (d.versionNotice case final notice?)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                        child: RaftComputerVersionNotice(
                          data: notice,
                          onUpgrade: () =>
                              upgrade(notice.upgradeTargetVersion ?? ''),
                          onOpenInstallGuide:
                              widget.actions.openInstallGuide ?? () {},
                        ),
                      ),
                    if (d.diskLowTitle case final diskTitle?)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                        child: RaftBanner(
                          key: const ValueKey('computer-disk-low-banner'),
                          title: diskTitle,
                          description: 'Agents on this computer may fail to save work or start. Raft removes its own old migration data automatically; if space stays low, free up space on this computer.',
                          size: RaftBannerRecipeSize.sm,
                          titleGap: 4,
                        ),
                      ),
                    _nameSection(t, manage),
                    _descriptionSection(t, manage),
                    _infoSection(t),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                      child: _col(spacing: 24, [
                        if (!isComputer && manage) ?_migrateBlock(t),
                        if (!isComputer && !manage && !online)
                          _connectionAdminOnly(t),
                        if (isComputer && !online)
                          d.upgradeLink == RaftComputerUpgradeLink.reconnecting
                              ? _reconnectingCard(t, manage)
                              : _recoveryCard(t, manage),
                        _agentsSection(t, manage),
                        if (online)
                          _rule(
                            t,
                            key: const ValueKey('computer-section-workspaces'),
                            top: true,
                            padding: const EdgeInsets.only(top: 16),
                            child: _workspacesSection(t, manage),
                          ),
                        if (manage) _actionsSection(t),
                      ]),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(BuildContext context, RaftTokens t) => RaftStatusBarSource(
    color: t.sidebar,
    child: Container(
      key: widget.headerKey ?? const ValueKey('computer-section-header'),
      color: t.sidebar,
      child: RaftPanelHeaderBar(
        title: d.name,
        iconAlwaysVisible: true,
        onBack: widget.onBack,
        backKey: widget.backKey,
        actions: [
          if (widget.onClose case final close?) _closeButton(context, close),
        ],
        iconSlot: RaftPanelHeaderIconTile(
          glyph: d.deviceGlyph,
          background: t.ui.fillMuted,
          borderless: true,
        ),
      ),
    ),
  );

  Widget _identity(RaftTokens t) {
    final (tone, badgeVariant, statusLabel) = online
        ? (
            RaftStatusVariant.success,
            RaftBadgeRecipeVariant.success,
            'Connected',
          )
        : upgrading
        ? (
            RaftStatusVariant.primary,
            RaftBadgeRecipeVariant.primary,
            'Updating…',
          )
        : (RaftStatusVariant.default_, RaftBadgeRecipeVariant.muted, 'Offline');
    return _rule(
      t,
      key: const ValueKey('computer-section-identity'),
      top: false,
      padding: const EdgeInsets.all(20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          const RaftIconTile(
            glyph: RaftGlyph.monitor,
            size: RaftIconTileSize.lg,
          ),
          Expanded(
            child: _col(align: CrossAxisAlignment.start, spacing: 4, [
              _ellipsis(d.name, raftPanelTitleStyle(t)),
              RaftBadge(
                label: raftText(context, statusLabel),
                appearance: RaftBadgeRecipeAppearance.soft,
                variant: badgeVariant,
                leading: RaftStatus(variant: tone),
              ),
              if ((d.hostname ?? '').isNotEmpty)
                Text(
                  d.hostname!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.scale(
                    RaftTypeScale.monoMeta,
                    mono: true,
                    color: t.ui.foregroundHint,
                  ),
                ),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _section(
    RaftTokens t,
    String name,
    List<Widget> children, {
    double spacing = 0,
  }) => _rule(
    t,
    key: ValueKey('computer-section-$name'),
    top: false,
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    child: _col(spacing: spacing, children),
  );

  Widget _saveCancel(bool saving, VoidCallback save, VoidCallback cancel) =>
      Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          _smallButton(
            context,
            'Save',
            variant: RaftButtonRecipeVariant.accent,
            onPressed: saving ? null : save,
          ),
          _smallButton(context, 'Cancel', onPressed: saving ? null : cancel),
        ],
      );

  Widget _fieldError(RaftTokens t, String error) => RaftCssText(
    raftText(context, error),
    style: _boldCaption(t, color: t.product.brutalOrange),
  );

  Widget _nameSection(RaftTokens t, bool manage) => _section(t, 'name', [
    RaftEditableEyebrow(
      'Name',
      editLabel: 'Edit Computer Name',
      editKey: const ValueKey('computer-edit-name'),
      onEdit: manage && !editingName
          ? () => setState(() {
              nameField.text = d.name;
              nameError = '';
              editingName = true;
            })
          : null,
    ),
    if (manage && editingName)
      RaftDismissScope(
        onDismiss: () => setState(() => editingName = false),
        child: _col(spacing: 6, [
          RaftRecipeInput(
            fieldKey: const ValueKey('computer-name-field'),
            controller: nameField,
            placeholder: 'Computer name',
            autofocus: true,
            onChanged: (_) {
              if (nameError.isNotEmpty) setState(() => nameError = '');
            },
            onSubmitted: (_) => saveName(),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: _saveCancel(
              savingName,
              saveName,
              () => setState(() => editingName = false),
            ),
          ),
          if (nameError.isNotEmpty) _fieldError(t, nameError),
        ]),
      )
    else
      RaftCssText(d.name, style: _body(t)),
  ], spacing: 4);

  Widget _descriptionSection(RaftTokens t, bool manage) {
    final description = d.description ?? '';
    return _section(t, 'description', [
      RaftEditableEyebrow(
        'Description',
        editLabel: 'Edit Computer Description',
        editKey: const ValueKey('computer-edit-description'),
        onEdit: manage && !editingDescription
            ? () => setState(() {
                descriptionField.text = description;
                descriptionError = '';
                editingDescription = true;
              })
            : null,
      ),
      if (manage && editingDescription)
        RaftDismissScope(
          onDismiss: () => setState(() => editingDescription = false),
          child: CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.enter, control: true):
                  saveDescription,
              const SingleActivator(LogicalKeyboardKey.enter, meta: true):
                  saveDescription,
            },
            child: _col(spacing: 6, [
              RaftRecipeTextarea(
                fieldKey: const ValueKey('computer-description-field'),
                controller: descriptionField,
                placeholder: 'What is this computer used for?',
                minHeight: 80,
                maxLength: 500,
                autofocus: true,
                onChanged: (_) => setState(() => descriptionError = ''),
              ),
              Row(
                children: [
                  _saveCancel(
                    savingDescription,
                    saveDescription,
                    () => setState(() => editingDescription = false),
                  ),
                  const Spacer(),
                  RaftCssText(
                    '${descriptionField.text.length}/500',
                    style: _mono(t, size: 11),
                  ),
                ],
              ),
              if (descriptionError.isNotEmpty) _fieldError(t, descriptionError),
            ]),
          ),
        )
      else
        RaftCssText(
          description.isEmpty ? 'No description' : description,
          style: _body(
            t,
            line: 22.75,
            color: description.isEmpty ? t.muted : t.strong,
            italic: description.isEmpty,
          ),
        ),
    ], spacing: 4);
  }

  Widget _infoSection(RaftTokens t) {
    final version = d.computerVersion;
    final creator = d.creator;

    Widget versionValue() {
      if (version is String && version.isNotEmpty) {
        final outdated = d.versionKind == RaftComputerVersionKind.outdated;
        return Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'v$version',
                style: _mono(
                  t,
                  size: 14,
                  line: 20,
                  color: outdated ? t.product.brutalOrange : t.strong,
                  weight: outdated ? FontWeight.w700 : null,
                ),
              ),
              if (d.versionKind == RaftComputerVersionKind.current)
                TextSpan(text: ' · Up to date', style: _caption(t)),
              if (outdated)
                TextSpan(
                  text: ' · v${d.availableVersion} available',
                  style: _boldCaption(t, color: t.product.brutalOrange),
                ),
              if (d.releaseNotes case final notes? when !online) ...[
                const TextSpan(text: ' '),
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: RaftReleaseNotesLink(notes: notes),
                ),
              ],
            ],
          ),
        );
      }
      return _emptyText(t, online ? 'Reading version…' : '—');
    }

    Widget creatorValue() {
      if (creator == null) return _emptyText(t, 'No creator');
      final row = Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          RaftAvatarSlot(
            name: creator.name,
            agent: false,
            avatarUrl: creator.avatarUrl,
            slot: RaftAvatarSlotContext.creatorLink,
          ),
          RaftCssText(creator.name, style: _bold(t)),
          RaftCssText('@${creator.handle}', style: _mono(t)),
        ],
      );
      final open = widget.actions.openCreator;
      return open == null
          ? row
          : RaftInteractive(
              key: const ValueKey('computer-creator-link'),
              onPressed: open,
              semanticLabel: '${creator.name} @${creator.handle}',
              builder: (_, _) => row,
            );
    }

    return _section(t, 'info', [
      const RaftSectionEyebrow('Info'),
      if ((d.os ?? '').isNotEmpty)
        RaftKeyValueRow(label: 'OS', value: d.os!, mono: true),
      if (isComputer)
        RaftKeyValueRow.child(label: 'Computer version', child: versionValue()),
      if (isComputer &&
          !d.canManage &&
          online &&
          d.versionKind == RaftComputerVersionKind.outdated)
        _noteText(
          t,
          raftFormat(
            context,
            'v{version} is available. Ask an admin to upgrade.',
            {'version': d.availableVersion ?? ''},
          ),
          key: const ValueKey('computer-upgrade-ask-admin'),
        ),
      if (online && d.runtimeDetection != null)
        RaftRuntimeDetectionNotice(
          detection: d.runtimeDetection!,
          canRescan:
              d.canRescanRuntimes && widget.actions.rescanRuntimes != null,
          rescan: widget.actions.rescanRuntimes ?? () async {},
        ),
      RaftKeyValueRow.child(
        label: 'Detected runtimes',
        child:
            widget.actions.runtimeChips?.call() ??
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final (i, (label, detected)) in d.runtimes.indexed)
                  widget.actions.runtimeChip?.call(i) ??
                      RaftRuntimeChip(label: label, detected: detected),
              ],
            ),
      ),
      Wrap(
        spacing: 32,
        runSpacing: 12,
        children: [
          RaftKeyValueRow.child(
            label: 'Created',
            child: DefaultTextStyle.merge(
              style: const TextStyle(
                fontFeatures: [FontFeature.tabularFigures()],
              ),
              child: RaftCssText(d.createdLabel),
            ),
          ),
          if (isComputer)
            RaftKeyValueRow.child(label: 'Creator', child: creatorValue()),
          RaftKeyValueRow.child(
            label: 'Owner',
            child: RaftComputerOwnerValue(
              owner: d.owner,
              openOwner: widget.actions.openOwner,
              transfer: widget.actions.transferOwner,
              makeMine: widget.actions.makeMine,
            ),
          ),
        ],
      ),
    ], spacing: 12);
  }

  Widget _commandStep(
    RaftTokens t,
    String label,
    String command, {
    String? copyLabel,
  }) => _col(spacing: 4, [
    RaftCssText(label, style: _boldCaption(t, color: t.muted)),
    RaftCopyableCode(command, copyLabel: copyLabel ?? 'Copy $label command'),
  ]);

  Widget? _migrateBlock(RaftTokens t) {
    final c = d.commands;
    if (c == null) return null;
    final windows = d.windows;
    return _col(key: const ValueKey('computer-section-migrate'), spacing: 8, [
      RaftSectionEyebrow(
        'Migrate to Computer${windows ? ' · Windows x64' : ''}',
      ),
      _noteText(
        t,
        "Raft Computer replaces the legacy app — it runs the agents on this computer and keeps itself up to date. Migrating keeps this computer's agents. Run this on the computer itself (${windows ? 'Windows x64 PowerShell' : 'macOS / Linux'}):",
      ),
      _col(spacing: 12, [
        _commandStep(t, '1. Install', c.install),
        _commandStep(t, '2. Setup', c.setup),
      ]),
    ]);
  }

  Widget _connectionAdminOnly(RaftTokens t) =>
      _col(align: CrossAxisAlignment.start, spacing: 8, [
        const RaftSectionEyebrow('Connection'),
        RaftCssText(
          'Connect commands and API key rotation are admin-only.',
          style: _mono(t),
        ),
      ]);

  Widget _reconnectingCard(RaftTokens t, bool manage) => RaftCard(
    key: const ValueKey('computer-upgrade-reconnecting'),
    padding: const EdgeInsets.all(16),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 4),
          child: RaftSpinner(size: 12),
        ),
        Expanded(
          child: _col(align: CrossAxisAlignment.start, spacing: 4, [
            RaftCssText(
              raftFormat(
                context,
                "Upgrading to v{version}. The Computer is restarting and will reconnect when it's done.",
                {'version': d.upgradeVersion},
              ),
              style: _bold(t),
            ),
            if (manage)
              _commandRichText(
                t,
                raftText(
                  context,
                  "If it doesn't reconnect within a few minutes, run {command} on that machine to check.",
                ),
              ),
          ]),
        ),
      ],
    ),
  );

  Widget? _outcomeLine(
    RaftTokens t,
    RaftComputerUpgradeOutcome outcome,
    Key key,
  ) {
    if (outcome == RaftComputerUpgradeOutcome.none) return null;
    final color = t.colors['warning-strong'];
    if (outcome == RaftComputerUpgradeOutcome.refusedUnknown) {
      return _noteText(
        t,
        raftText(context, "Can't upgrade right now. Try again later."),
        key: key,
        color: color,
      );
    }
    final template = switch (outcome) {
      RaftComputerUpgradeOutcome.failed => "The upgrade didn't complete; still on v{version}. Run {command} on that machine to check.",
      RaftComputerUpgradeOutcome.noResponseOldComputer => "This Computer's version is too old to report what happened to the upgrade: it may not be running as a service, or the installer stopped early. Run {command} on that machine; the result shows in the terminal.",
      _ => 'The last upgrade got no response from the Computer. Run {command} on that machine to check.',
    };
    return _commandRichText(
      t,
      raftFormat(context, template, {'version': d.computerVersion ?? ''}),
      key: key,
      style: _note(t, color: color),
    );
  }

  Widget _recoveryCard(RaftTokens t, bool manage) {
    final c = d.commands;
    return _col(
      key: const ValueKey('computer-section-recovery-card'),
      spacing: 8,
      [
        _terminalEyebrow(t, 'Bring this computer back online'),
        if (d.upgradeLink == RaftComputerUpgradeLink.overdue)
          _noteText(
            t,
            raftFormat(
              context,
              "It didn't reconnect after the upgrade to v{version}.",
              {'version': d.upgradeVersion},
            ),
            key: const ValueKey('computer-upgrade-reconnect-overdue'),
            color: t.colors['warning-strong'],
          ),
        if (!manage)
          _noteText(
            t,
            'This computer is offline . Bringing it back online is admin-only.',
          )
        else if (c != null)
          _col(spacing: 16, [
            ?_outcomeLine(
              t,
              d.requestOutcome,
              const ValueKey('computer-upgrade-request-outcome'),
            ),
            _commandGroup(
              t,
              "This computer is set up on /${d.slug} but isn't connected right now. Run this on that computer to bring it back:",
              [c.restart],
            ),
            _commandGroup(t, "Not sure why it's offline? Check with:", [
              c.status,
              c.doctor,
            ]),
            _rule(
              t,
              top: true,
              padding: const EdgeInsets.only(top: 12),
              child: _col(spacing: 8, [
                Container(
                  height: 24,
                  alignment: Alignment.topLeft,
                  // ds-allow: Web MachineDetailPanel.tsx inline button in the parent 24px line box (browser baseline offset, no class)
                  padding: const EdgeInsets.only(top: 5),
                  child: RaftUnderlineTextButton(
                    key: const ValueKey('computer-recovery-setup-toggle'),
                    label: showRecoverySetup
                        ? 'Hide Install and Setup Commands'
                        : 'raft-computer: command not found? Install or re-run setup',
                    style: _boldCaption(t, color: t.muted),
                    onPressed: () =>
                        setState(() => showRecoverySetup = !showRecoverySetup),
                  ),
                ),
                if (showRecoverySetup)
                  _col(spacing: 12, [
                    _noteText(
                      t,
                      'If the command is not installed, run Install first. Then re-run Setup to reconnect this computer.',
                    ),
                    _commandStep(
                      t,
                      '1. Install',
                      c.install,
                      copyLabel: 'Copy Install Command',
                    ),
                    _commandStep(
                      t,
                      '2. Setup',
                      c.setup,
                      copyLabel: 'Copy Setup Command',
                    ),
                  ]),
              ]),
            ),
          ]),
      ],
    );
  }

  Widget _agentsSection(RaftTokens t, bool manage) {
    final list = d.agents;
    final allSelected = list.isNotEmpty && selected.length == list.length;
    final hasOnline = list.any((a) => selected.contains(a.id) && a.online);
    final hasOffline = list.any((a) => selected.contains(a.id) && !a.online);
    void toggleAgent(String id) => setState(() {
      if (!selected.remove(id)) selected.add(id);
    });

    final action = Wrap(
      spacing: 6,
      runSpacing: 6,
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (manage && list.isNotEmpty) ...[
          if (selectionMode) ...[
            _smallButton(
              context,
              allSelected ? 'Clear All' : 'Select all',
              key: const ValueKey('computer-agents-select-all'),
              glyph: RaftGlyph.check,
              onPressed: () => setState(() {
                if (allSelected) {
                  selected.clear();
                } else {
                  selected.addAll([for (final a in list) a.id]);
                }
              }),
            ),
            _smallButton(
              context,
              'Cancel',
              variant: RaftButtonRecipeVariant.ghost,
              glyph: RaftGlyph.x,
              onPressed: () => setState(() {
                selectionMode = false;
                selected.clear();
                bulkError = '';
              }),
            ),
          ] else
            _smallButton(
              context,
              'Select',
              key: const ValueKey('computer-agents-select'),
              glyph: RaftGlyph.check,
              onPressed: () => setState(() => selectionMode = true),
            ),
        ],
        if (manage && !selectionMode)
          _smallButton(
            context,
            'Create Agent',
            glyph: RaftGlyph.plus,
            variant: RaftButtonRecipeVariant.accent,
            onPressed: widget.actions.createAgent ?? () {},
          ),
      ],
    );

    Widget agentRow(RaftComputerAgent a) {
      final viewport = MediaQuery.sizeOf(context).width;
      final avatar = RaftAvatarSlot(
        name: a.name,
        avatarUrl: a.avatarUrl,
        slot: RaftAvatarSlotContext.surfaceList,
      );
      final isSelected = selected.contains(a.id);
      final row = RaftAvatarListRow(
        key: ValueKey('computer-agent-${a.id}'),
        avatar: selectionMode
            ? Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 12,
                children: [
                  RaftCheckboxIndicator(
                    checked: isSelected,
                    previewOnHover: true,
                  ),
                  avatar,
                ],
              )
            : avatar,
        name: a.name,
        subtitle: a.subtitle,
        rightContent: [
          RaftActivityDot(color: raftActivityDotColor(t, a.activity)),
          if (viewport >= 640)
            Flexible(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: math.min(512, viewport * .42),
                ),
                child: _ellipsis(a.activityText, _mono(t)),
              ),
            ),
        ],
        selected: selectionMode && manage && isSelected,
        background: d.highlightedAgentIds.contains(a.id)
            ? t.colors['success-soft']
            : selectionMode && isSelected
            ? null
            : t.sidebar,
        onTap: selectionMode
            ? () => toggleAgent(a.id)
            : () => widget.actions.openAgent?.call(a.id),
      );
      if (!selectionMode) return row;
      return RaftTooltip(
        message: raftText(
          context,
          isSelected ? 'Deselect agent' : 'Select agent',
        ),
        child: Semantics(
          container: true,
          button: true,
          label: raftFormat(
            context,
            isSelected ? 'Deselect {name}' : 'Select {name}',
            {'name': a.name},
          ),
          excludeSemantics: true,
          onTap: () => toggleAgent(a.id),
          child: row,
        ),
      );
    }

    return _col(key: const ValueKey('computer-section-agents'), spacing: 12, [
      RaftSectionHeader(
        label: 'Agents on this computer',
        count: list.length,
        action: action,
        wrap: true,
      ),
      if (list.isEmpty)
        _emptyText(t, 'No agents on this computer yet')
      else
        _col(spacing: 8, [
          ?widget.agentNotice,
          if (manage && selected.isNotEmpty)
            RaftCard.item(
              selected: true,
              interactive: false,
              selectedBackground: t.sidebar,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: _col(spacing: 8, [
                RaftAutoMarginWrap(
                  children: [
                    RaftSectionEyebrow(
                      '${selected.length} selected',
                      color: t.strong,
                    ),
                    _smallButton(
                      context,
                      bulkAction == RaftComputerBulk.start
                          ? 'Starting…'
                          : 'Start',
                      glyph: RaftGlyph.play,
                      variant: RaftButtonRecipeVariant.success,
                      tooltip: online
                          ? 'Start selected offline agents'
                          : 'Computer must be online to start agents',
                      onPressed: bulkAction == null && hasOffline && online
                          ? () => runBulk(RaftComputerBulk.start)
                          : null,
                    ),
                    _smallButton(
                      context,
                      'Stop',
                      key: const ValueKey('computer-bulk-stop'),
                      tooltip: 'Stop selected online agents',
                      glyph: RaftGlyph.square,
                      onPressed: bulkAction == null && hasOnline
                          ? showStopConfirm
                          : null,
                    ),
                    _smallButton(
                      context,
                      'Restart / reset',
                      key: const ValueKey('computer-bulk-restart-reset'),
                      tooltip: online ? 'Restart or reset selected agents' : 'Computer must be online to restart or reset agents',
                      glyph: RaftGlyph.rotateCcw,
                      onPressed: bulkAction == null && online
                          ? showResetOptions
                          : null,
                    ),
                    if (widget.actions.changeModel != null)
                      _smallButton(
                        context,
                        'Change Model',
                        key: const ValueKey('computer-bulk-change-model'),
                        tooltip:
                            'Change runtime and model for the selected agents',
                        glyph: RaftGlyph.arrowLeftRight,
                        onPressed: bulkAction != null || changingModel
                            ? null
                            : _changeSelectedModel,
                      ),
                  ],
                ),
                if (bulkError.isNotEmpty)
                  RaftBanner(
                    description: bulkError,
                    descriptionWeight: FontWeight.w700,
                    size: RaftBannerRecipeSize.sm,
                  ),
              ]),
            ),
          for (final a in list) agentRow(a),
        ]),
    ]);
  }

  Future<void> _changeSelectedModel() async {
    final machineId = d.id;
    setState(() => changingModel = true);
    final finished = await widget.actions.changeModel!(selected.toList());
    if (!mounted || d.id != machineId) return;
    setState(() {
      changingModel = false;
      if (finished) {
        selected.clear();
        selectionMode = false;
      }
    });
  }

  Widget _workspacesSection(RaftTokens t, bool manage) {
    const order = {'orphan': 0, 'deleted': 1, 'stopped': 2, 'active': 3};
    final sorted = [...workspaces]
      ..sort((a, b) => (order[a.status] ?? 3).compareTo(order[b.status] ?? 3));
    final orphan = workspaces.where((e) => e.status == 'orphan').length;
    final deleted = workspaces.where((e) => e.status == 'deleted').length;
    return _col(spacing: 8, [
      RaftSectionHeader(
        label: 'Agent workspaces',
        icon: RaftIcon(RaftGlyph.folderOpen, size: 14, color: t.strong),
        action: _smallButton(
          context,
          scanning
              ? 'Scanning…'
              : scanned
              ? 'Rescan'
              : 'Scan',
          key: const ValueKey('computer-workspaces-scan'),
          glyph: RaftGlyph.refreshCw,
          onPressed: scanning ? null : scan,
        ),
      ),
      if (!scanned && !scanning)
        _emptyText(
          t,
          'Click Scan to check for workspace directories on this computer.',
          size: 12,
          line: 16,
        ),
      if (scanned && workspaces.isEmpty)
        _emptyText(t, 'No workspace directories yet', size: 12, line: 16),
      if (scanned && orphan > 0)
        RaftBanner(
          size: RaftBannerRecipeSize.sm,
          description:
              '$orphan orphaned ${orphan == 1 ? 'workspace' : 'workspaces'} found — no matching agent record exists for these directories.',
          strongPrefix: '$orphan orphaned',
        ),
      if (scanned && deleted > 0) _deletedWorkspaceNote(t, deleted),
      if (sorted.isNotEmpty)
        _col(spacing: 6, [
          for (final ws in sorted) _workspaceRow(t, ws, manage),
        ]),
    ]);
  }

  Widget _deletedWorkspaceNote(RaftTokens t, int count) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: t.ui.fillMuted,
      border: Border.all(color: t.line, width: 2),
    ),
    child: Text.rich(
      TextSpan(
        style: _body(t, size: 12, line: 16),
        children: raftRichText(
          context,
          count == 1
              ? '<strong>{count} archived-agent</strong> workspace found — the agent is archived but its files are still on this Computer. Delete them if they are no longer needed.'
              : '<strong>{count} archived-agent</strong> workspaces found — the agent is archived but its files are still on this Computer. Delete them if they are no longer needed.',
          {
            'strong': (inner) => TextSpan(
              text: inner,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          },
          values: {'count': count},
        ),
      ),
    ),
  );

  Widget _workspaceRow(RaftTokens t, RaftComputerWorkspace ws, bool manage) {
    final status = ws.status;
    final (border, fill) = switch (status) {
      'orphan' => (t.ui.warning, t.colors['warning-soft']),
      'deleted' => (t.line, t.ui.fillMuted),
      _ => (t.line, null),
    };
    final meta = _mono(t, size: 10, line: 15);
    return Container(
      key: ValueKey('computer-workspace-${ws.directoryName}'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: fill,
        border: Border.all(color: border, width: 2),
      ),
      child: Row(
        spacing: 8,
        children: [
          RaftIcon(RaftGlyph.folderOpen, size: 14, color: t.muted),
          Expanded(
            child: _col(align: CrossAxisAlignment.start, spacing: 2, [
              Row(
                spacing: 8,
                children: [
                  Flexible(child: _ellipsis(ws.label, _boldCaption(t))),
                  RaftRecipeBadge(
                    status == 'deleted'
                        ? raftText(context, 'archived')
                        : status,
                    appearance: RaftBadgeRecipeAppearance.solid,
                    variant: switch (status) {
                      'active' => RaftBadgeRecipeVariant.success,
                      'orphan' => RaftBadgeRecipeVariant.warning,
                      _ => RaftBadgeRecipeVariant.muted,
                    },
                  ),
                ],
              ),
              RaftCssText(ws.location, style: meta),
              if (status == 'deleted' || status == 'orphan')
                RaftCssText(
                  status == 'deleted'
                      ? raftText(
                          context,
                          'Agent archived. Workspace still on this Computer.',
                        ).toUpperCase()
                      : 'NO MATCHING AGENT RECORD FOUND.',
                  style: _bold(
                    t,
                    size: 10,
                    line: 15,
                    color: status == 'orphan'
                        ? t.product.brutalOrange
                        : t.muted,
                  ).copyWith(letterSpacing: .25),
                ),
              Wrap(
                spacing: 12,
                children: [
                  for (final label in [
                    ws.sizeLabel,
                    ws.filesLabel,
                    ?ws.modifiedLabel,
                  ])
                    RaftCssText(label, style: meta),
                ],
              ),
            ]),
          ),
          if (manage)
            RaftRecipeButton(
              key: ValueKey('computer-workspace-delete-${ws.directoryName}'),
              variant: RaftButtonRecipeVariant.danger,
              size: RaftButtonRecipeSize.sm,
              padding: const EdgeInsets.all(4),
              glyph: RaftGlyph.trash2,
              glyphSize: 14,
              tooltip: 'Delete workspace',
              onPressed: () => deleteWorkspace(ws),
            ),
        ],
      ),
    );
  }

  Widget _actionsSection(RaftTokens t) {
    final c = d.commands;
    return _rule(
      t,
      top: true,
      padding: const EdgeInsets.only(top: 16),
      child: _col(spacing: 12, [
        const RaftSectionEyebrow('Actions'),
        if (isComputer && online) _serviceCard(t, c),
        if (isComputer && c != null) _recoveryGuide(t, c),
        RaftCard(
          key: const ValueKey('computer-section-delete'),
          padding: const EdgeInsets.all(16),
          child: Row(
            spacing: 16,
            children: [
              Expanded(
                child: _col(align: CrossAxisAlignment.start, spacing: 2, [
                  RaftCssText('Delete computer', style: _bold(t)),
                  RaftCssText(
                    'Permanently remove this computer. All agents must be deleted first.',
                    style: _caption(t),
                  ),
                ]),
              ),
              _actionButton(
                'Delete computer',
                key: const ValueKey('computer-delete'),
                glyph: RaftGlyph.trash2,
                variant: RaftButtonRecipeVariant.danger,
                horizontal: 16,
                onPressed: deleteComputer,
              ),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _serviceCard(RaftTokens t, RaftComputerCommandSet? c) {
    final service = d.service;
    final kind = service?.kind ?? RaftComputerServiceKind.reading;
    final upgradeCommands = kind == RaftComputerServiceKind.commands ? c : null;
    final progress = d.restartShared ? d.restartProgress : operation;
    final statusColor = progress?.error != null ? t.product.brutalRed : t.muted;
    return RaftCard(
      key: const ValueKey('computer-section-service'),
      padding: const EdgeInsets.all(16),
      child: _col([
        RaftCssText('Computer', style: _bold(t)),
        const SizedBox(height: 4),
        if (progress != null)
          progress.done
              ? Row(
                  spacing: 8,
                  children: [
                    RaftIcon(
                      progress.error != null
                          ? RaftGlyph.alertCircle
                          : RaftGlyph.checkCircle,
                      size: 14,
                      color: statusColor,
                    ),
                    Expanded(
                      child: RaftCssText(
                        raftText(context, progress.error ?? 'Restarted.'),
                        style: _mono(t, color: statusColor),
                      ),
                    ),
                  ],
                )
              : const RaftProgressBar(
                  tone: RaftProgressRecipeVariant.information,
                  label: 'Restarting…',
                )
        else ...[
          _noteText(
            t,
            service?.sentence ?? '',
            key: const ValueKey('computer-upgrade-status'),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (kind != RaftComputerServiceKind.upgrading)
                _actionButton(
                  'Restart',
                  key: const ValueKey('computer-restart'),
                  glyph: RaftGlyph.rotateCcw,
                  tooltip:
                      "Use this to restart when the Computer isn't responding.",
                  onPressed: restart,
                ),
              ?switch (kind) {
                RaftComputerServiceKind.upToDate
                    when service?.webUpgradeOn ?? false =>
                  _actionButton(
                    'Up to Date',
                    glyph: RaftGlyph.checkCircle,
                    variant: RaftButtonRecipeVariant.accent,
                  ),
                RaftComputerServiceKind.oneClick => _actionButton(
                  service?.failureHint != null
                      ? 'Try again from the web'
                      : (service?.recommendRepair ?? false)
                      ? 'Try upgrading from the web anyway'
                      : 'Upgrade to v${service?.version}',
                  key: const ValueKey('computer-upgrade'),
                  glyph: RaftGlyph.play,
                  variant: RaftButtonRecipeVariant.accent,
                  onPressed: () => upgrade(service!.version!),
                ),
                RaftComputerServiceKind.upgrading => _actionButton(
                  'Updating…',
                  glyph: RaftGlyph.play,
                  variant: RaftButtonRecipeVariant.accent,
                ),
                _ => null,
              },
              if (d.releaseNotes case final notes?)
                RaftReleaseNotesLink(notes: notes),
            ],
          ),
          if (_outcomeLine(
                t,
                service?.outcome ?? RaftComputerUpgradeOutcome.none,
                const ValueKey('computer-upgrade-request-outcome'),
              )
              case final line?) ...[
            const SizedBox(height: 8),
            line,
          ],
          ..._upgradeAdvice(t, service),
          if (kind == RaftComputerServiceKind.manualUpgrade &&
              (service?.installLines.isNotEmpty ?? false)) ...[
            const SizedBox(height: 12),
            _col(spacing: 8, [
              for (final line in service!.installLines)
                RaftCopyableCode(
                  key: const ValueKey('computer-upgrade-manual'),
                  line.command,
                  copyLabel: line.copyLabel,
                ),
            ]),
          ],
          if (upgradeCommands != null) ...[
            const SizedBox(height: 12),
            _col(spacing: 12, [
              _commandStep(
                t,
                '1. Install the latest version',
                upgradeCommands.install,
                copyLabel: 'Copy Install Command',
              ),
              _commandStep(
                t,
                '2. Restart',
                upgradeCommands.restartService,
                copyLabel: 'Copy Restart After Fresh Install Command',
              ),
            ]),
          ],
        ],
        if (c != null) ...[
          const SizedBox(height: 16),
          _rule(
            t,
            top: true,
            padding: const EdgeInsets.only(top: 16),
            child: _col(spacing: 12, [
              _col(spacing: 8, [
                _terminalEyebrow(t, "Verify from this computer's terminal"),
                _commandGroup(
                  t,
                  'If this page and the computer seem to disagree, ask the computer itself:',
                  [c.status, c.doctor],
                ),
              ]),
              _commandGroup(
                t,
                'Web buttons not responding? Restart from the terminal:',
                [c.restart],
              ),
            ]),
          ),
        ],
      ]),
    );
  }

  List<Widget> _upgradeAdvice(RaftTokens t, RaftComputerService? service) {
    if (service == null || service.kind != RaftComputerServiceKind.oneClick) {
      return const [];
    }
    final hint = service.failureHint;
    final failedOrRefused = service.outcome != RaftComputerUpgradeOutcome.none;
    final repair = service.recommendRepair && hint == null;
    final fallback =
        failedOrRefused && (hint != null || !service.recommendRepair);
    if (!repair && !fallback) return const [];
    Widget lines(String key) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: _col(key: ValueKey(key), spacing: 8, [
        for (final line in service.installLines)
          RaftCopyableCode(line.command, copyLabel: line.copyLabel),
      ]),
    );
    return [
      const SizedBox(height: 12),
      if (repair) ...[
        RaftBanner(
          key: const ValueKey('computer-upgrade-repair-hint'),
          size: RaftBannerRecipeSize.sm,
          description: raftFormat(
            context,
            'An earlier installation on this computer was not finished, and upgrading from the web may fail until it is repaired. Recommended: run the install command on that machine once; it repairs the installation and installs v{version}.',
            {'version': service.version ?? ''},
          ),
        ),
        lines('computer-upgrade-repair'),
      ] else ...[
        if (hint != null)
          RaftBanner(
            key: const ValueKey('computer-upgrade-failure-hint'),
            size: RaftBannerRecipeSize.sm,
            descriptionBuilder: (style) =>
                RaftUpgradeFailureHintText(hint: hint, style: style),
          )
        else
          _noteText(
            t,
            raftText(context, 'Or upgrade on that machine with this command:'),
          ),
        lines('computer-upgrade-failure-manual'),
      ],
    ];
  }

  Widget _recoveryGuide(RaftTokens t, RaftComputerCommandSet c) {
    final key = '${d.id}|${d.online}';
    if (recoveryKey != key) {
      recoveryKey = key;
      recoveryGuide = null;
    }
    final open = recoveryGuide ?? !online;
    Widget step(
      String title,
      String description,
      String command,
      String copy,
    ) => _col([
      RaftCssText(title, style: _boldCaption(t)),
      _noteText(t, description),
      const SizedBox(height: 8),
      RaftCopyableCode(command, copyLabel: copy),
    ]);
    return RaftCard(
      key: const ValueKey('computer-section-recovery-guide'),
      padding: const EdgeInsets.all(16),
      child: _col(spacing: 12, [
        RaftInteractive(
          key: const ValueKey('computer-recovery-guide-toggle'),
          semanticLabel: open ? 'Hide Recovery Guide' : 'Show Recovery Guide',
          onPressed: () => setState(() => recoveryGuide = !open),
          builder: (_, _) => Row(
            spacing: 12,
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _terminalEyebrow(t, 'Recovery guide'),
                ),
              ),
              AnimatedRotation(
                turns: open ? .25 : 0,
                duration: Duration.zero,
                child: RaftIcon(
                  RaftGlyph.chevronRight,
                  size: 16,
                  color: t.muted,
                ),
              ),
            ],
          ),
        ),
        if (open)
          _rule(
            t,
            top: true,
            padding: const EdgeInsets.only(top: 12),
            child: _col(spacing: 16, [
              _noteText(
                t,
                'Start with the lightest recovery step and move down only if the problem continues.',
              ),
              step(
                '1. Restart',
                'Use this first when the service is stuck or an upgrade is not taking effect.',
                c.restart,
                'Copy Command',
              ),
              step(
                '2. Fresh install${d.windows ? ' · Windows x64' : ''}',
                "Reinstall the binary and supervisor without removing this computer's identity or credentials.",
                c.install,
                'Copy Fresh Install Command',
              ),
              step(
                '3. Restart after install',
                'Run this after the fresh install finishes so the service reloads the newly installed binary.',
                c.restartService,
                'Copy Restart After Fresh Install Command',
              ),
            ]),
          ),
      ]),
    );
  }
}

class RaftComputerNotFoundPanel extends StatelessWidget {
  const RaftComputerNotFoundPanel({super.key, this.onBack, this.onClose});

  final VoidCallback? onBack, onClose;

  @override
  Widget build(BuildContext context) => Column(
    key: const ValueKey('computer-not-found'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      RaftPanelHeaderBar(
        title: '',
        onBack: onBack,
        actions: [if (onClose != null) _closeButton(context, onClose!)],
      ),
      Expanded(
        child: RaftEmptyState(
          title: raftText(context, 'Computer not found'),
          detail: '',
          glyph: RaftGlyph.monitorX,
        ),
      ),
    ],
  );
}
