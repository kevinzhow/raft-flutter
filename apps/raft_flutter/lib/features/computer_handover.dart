// Web 1.45 features/computer/useComputerHandover.ts,
// ComputerHandoverButton.tsx, ComputerHandoverNotice.tsx and
// HandOverComputerDialog.tsx (#599 PR B; 更换授权人): hand a Computer over to
// another owner or admin of the server. The page reads the pending handover
// and what the viewer may do (GET …/machines/:machineId/handover) once per
// Computer, as Web does; the server sends no event for it. The designee
// completes it on that machine (`raft-computer handover accept`), not here.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/user_error.dart';
import '../data/workspace_controller.dart';
import '../data/workspace_entity_directory.dart';
import 'management_support.dart' show pageIdentity;

/// shared ComputerHandoverState.
class ComputerHandoverState {
  const ComputerHandoverState({
    required this.canDesignate,
    required this.canCancel,
    required this.upgradeRequired,
    this.minimumComputerVersion,
    this.toId,
    this.toName,
    this.expiresAt,
  });

  /// The pending handover's designee (null: none pending).
  final String? toId, toName;
  final DateTime? expiresAt;
  final bool canDesignate, canCancel, upgradeRequired;
  final String? minimumComputerVersion;

  bool get pending => toId != null;

  static ComputerHandoverState? parse(Object? raw) {
    if (raw is! Map) return null;
    final handover = raw['handover'];
    final to = handover is Map ? handover['to'] : null;
    final toId = to is Map ? to['id'] : null;
    String? name;
    if (to is Map) {
      final display = to['displayName'];
      name = display is String && display.isNotEmpty
          ? display
          : '${to['name'] ?? toId}';
    }
    final expires = handover is Map ? handover['expiresAt'] : null;
    return ComputerHandoverState(
      canDesignate: raw['canDesignate'] == true,
      canCancel: raw['canCancel'] == true,
      upgradeRequired: raw['upgradeRequired'] == true,
      minimumComputerVersion: raw['minimumComputerVersion'] as String?,
      toId: toId is String ? toId : null,
      toName: toId is String ? name : null,
      expiresAt: expires is String ? DateTime.tryParse(expires) : null,
    );
  }
}

/// useComputerHandover: the page's Computer's handover, null until read and
/// when the read fails or the machine is not a Computer (the page then offers
/// nothing). It owns the open HandOverComputerDialog: the dialog acts only on
/// the Computer it opened for, and closes once the page shows another one,
/// the page identity (session, server, role) changes, the server no longer
/// lets this viewer hand it over, or the page goes away.
class ComputerHandover extends ChangeNotifier {
  ComputerHandover(this.w);

  final WorkspaceController w;
  String? _scope, _path;
  ({String scope, ComputerHandoverState? state})? _answer;
  int _read = 0;
  bool _disposed = false;
  Route<void>? _dialog;

  /// The page identity and handover path of [path], as [watch] pins them.
  String _scopeOf(String? path) => '${pageIdentity(w)}|$path';

  /// The scope the page shows now; null once disposed, with nothing to read,
  /// or when the page identity changed since [watch] pinned it.
  String? get _live =>
      !_disposed && _path != null && _scope == _scopeOf(_path) ? _scope : null;

  ComputerHandoverState? get state {
    final scope = _live;
    return scope != null && _answer?.scope == scope ? _answer!.state : null;
  }

  /// Follows the page's Computer: a new one is read at once, and an open
  /// dialog for another one closes.
  void watch({
    required String serverId,
    required String machineId,
    required bool isComputer,
  }) {
    final path = isComputer && serverId.isNotEmpty
        ? '/servers/$serverId/machines/$machineId/handover'
        : null;
    final scope = _scopeOf(path);
    if (scope == _scope) return;
    _scope = scope;
    _path = path;
    closeDialog();
    if (path != null) unawaited(reload());
  }

  Future<void> reload() async {
    final path = _path, scope = _live, read = ++_read;
    if (path == null || scope == null) return;
    ComputerHandoverState? state;
    try {
      state = ComputerHandoverState.parse(await w.query(path));
    } catch (_) {
      // Not read: the page offers nothing.
    }
    if (read != _read || scope != _live) return;
    _accept(scope, state);
  }

  void _accept(String scope, ComputerHandoverState? state) {
    _answer = (scope: scope, state: state);
    if (state == null || !state.canDesignate || state.upgradeRequired) {
      closeDialog();
    }
    notifyListeners();
  }

  /// Opens HandOverComputerDialog for [machine], the Computer shown now. Its
  /// Hand over is pinned to that Computer and page identity.
  Future<void> openDialog(
    BuildContext context,
    Map<String, dynamic> machine,
  ) async {
    final scope = _live;
    if (scope == null || state?.canDesignate != true) return;
    closeDialog();
    final route = _dialog = handOverComputerDialogRoute(
      context,
      w,
      machine,
      handOver: (toUserId) => _write(scope, 'POST', {'toUserId': toUserId}),
    );
    try {
      await Navigator.of(context, rootNavigator: true).push(route);
    } finally {
      if (identical(_dialog, route)) _dialog = null;
    }
  }

  /// DELETE: cancel the pending handover, or decline it as its designee.
  /// Throws (and reads again) when the server refuses.
  Future<void> cancel() => _write(_live, 'DELETE', null);

  /// Sends only while [scope] is still the one shown; throws otherwise, and
  /// when the server refuses (then reads again).
  Future<void> _write(String? scope, String method, Object? data) async {
    final path = _path;
    if (scope == null || scope != _live || path == null) {
      throw StateError('This Computer is no longer the one shown.');
    }
    try {
      final answer = await w.command(method, path, data: data);
      if (scope != _live) return;
      // The answer is newer than any read still on its way.
      _read++;
      _accept(scope, ComputerHandoverState.parse(answer));
    } catch (_) {
      if (scope == _live) unawaited(reload());
      rethrow;
    }
  }

  /// Removes this page's own dialog (never whichever route is now on top),
  /// after the frame: the Navigator may be building. The page calls it when
  /// another page covers it.
  void closeDialog() {
    final route = _dialog;
    _dialog = null;
    if (route?.isActive != true) return;
    // Every caller is in a frame or schedules one (the page rebuilds).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (route!.isActive) route.navigator?.removeRoute(route);
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _read++;
    closeDialog();
    super.dispose();
  }
}

/// ComputerHandoverButton: Hand over, beside who it is attached by, for those
/// the server lets designate; not while the Computer is below the handover
/// version (the notice says to upgrade it first).
Widget? computerHandoverButton(
  BuildContext context,
  WorkspaceController w,
  Map<String, dynamic> machine,
  ComputerHandover handover,
) {
  final state = handover.state;
  final attacher = machine['creator'];
  if (state == null ||
      !state.canDesignate ||
      state.upgradeRequired ||
      attacher is! Map ||
      attacher['id'] is! String) {
    return null;
  }
  return RaftButton(
    key: const ValueKey('computer-hand-over'),
    label: 'Hand over',
    uiVariant: RaftButtonVariant.standard,
    uiSize: RaftButtonSize.md,
    onPressed: () => unawaited(handover.openDialog(context, machine)),
  );
}

/// Whether [ComputerHandoverNotice] has something to say.
bool computerHandoverHasNotice(ComputerHandoverState? state) =>
    state != null &&
    (state.pending || (state.canDesignate && state.upgradeRequired));

/// Web `dateStyle: "medium", timeStyle: "short"` in the display language.
String handoverExpires(BuildContext context, DateTime at) {
  final zh = Localizations.maybeLocaleOf(context)?.languageCode == 'zh';
  final local = at.toLocal();
  try {
    final date = DateFormat.yMMMd(zh ? 'zh_CN' : 'en').format(local);
    return (zh
            ? '$date ${DateFormat.Hm('zh_CN').format(local)}'
            : '$date, ${DateFormat.jm('en').format(local)}')
        .replaceAll(' ', ' ');
  } catch (_) {
    return local.toString();
  }
}

/// ComputerHandoverNotice: under the Computer's details, the pending handover
/// (to whom and until when) with Cancel handover, or Decline for its
/// designee; else, for those who may hand it over, "upgrade this Computer
/// first". An info banner with at most one button.
class ComputerHandoverNotice extends StatefulWidget {
  const ComputerHandoverNotice({
    super.key,
    required this.controller,
    required this.handover,
  });

  final WorkspaceController controller;
  final ComputerHandover handover;

  @override
  State<ComputerHandoverNotice> createState() => _ComputerHandoverNoticeState();
}

class _ComputerHandoverNoticeState extends State<ComputerHandoverNotice> {
  bool canceling = false;

  Future<void> _cancel() async {
    final failed = raftText(
      context,
      "Couldn't cancel the handover. Try again.",
    );
    setState(() => canceling = true);
    try {
      await widget.handover.cancel();
    } catch (error) {
      logUserError(error, where: 'cancel computer handover');
      if (mounted) {
        showRaftToast(context, failed, tone: RaftToastRecipeTone.warning);
      }
    } finally {
      if (mounted) setState(() => canceling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.handover.state;
    if (state == null) return const SizedBox.shrink();
    if (state.pending) {
      final you = state.toId == widget.controller.client.user?.id;
      final name = state.toName ?? '';
      final expires = state.expiresAt == null
          ? ''
          : handoverExpires(context, state.expiresAt!);
      return RaftBanner(
        key: const ValueKey('computer-handover-pending'),
        status: RaftBannerRecipeStatus.info,
        glyph: RaftGlyph.info,
        live: false,
        title: you
            ? 'Handing over to you'
            : raftFormat(context, 'Handing over to {name}', {'name': name}),
        description: you
            ? raftFormat(
                context,
                'To take it over, run raft-computer handover accept /{slug} on this machine and sign in with your account by {expires}. Then switch its Claude and Codex sign-ins to your own.',
                {
                  'slug': '${widget.controller.server?.json['slug'] ?? ''}',
                  'expires': expires,
                },
              )
            : raftFormat(
                context,
                '{name} has until {expires} to sign in on this machine; then it is attached by them.',
                {'name': name, 'expires': expires},
              ),
        action: state.canCancel
            ? RaftButton(
                key: const ValueKey('computer-handover-cancel'),
                label: you ? 'Decline' : 'Cancel handover',
                uiVariant: RaftButtonVariant.standard,
                uiSize: RaftButtonSize.md,
                loading: canceling,
                onPressed: canceling ? null : () => unawaited(_cancel()),
              )
            : null,
      );
    }
    if (state.canDesignate && state.upgradeRequired) {
      return RaftBanner(
        key: const ValueKey('computer-handover-upgrade-first'),
        status: RaftBannerRecipeStatus.info,
        glyph: RaftGlyph.info,
        live: false,
        description: raftFormat(
          context,
          'Upgrade this Computer first: handing it over needs Raft Computer {version} or later.',
          {'version': state.minimumComputerVersion ?? ''},
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

/// HandOverComputerDialog: "Hand over this Computer" to an owner or admin of
/// the server other than who attached it (an admin may pick themselves).
/// [handOver] throws to keep the dialog open with the failure shown. A sheet
/// on a phone, as Transfer owner. The dialog is built here, from the
/// caller's context while it is mounted: the route may rebuild after the
/// caller is gone, until its owner removes it.
RaftPresentedRoute<void> handOverComputerDialogRoute(
  BuildContext context,
  WorkspaceController w,
  Map<String, dynamic> machine, {
  required Future<void> Function(String toUserId) handOver,
}) {
  final directory = w.services.entityDirectory
    ..ensure(const [WorkspaceEntityKind.members]);
  final attacher = machine['creator'] as Map? ?? const {};
  final attacherName = '${attacher['displayName'] ?? ''}'.isNotEmpty
      ? '${attacher['displayName']}'
      : '${attacher['name'] ?? ''}';
  final dialog = _HandOverDialog(
    computerName: '${machine['name'] ?? ''}',
    serverSlug: '${w.server?.json['slug'] ?? ''}',
    attacherUserId: '${attacher['id'] ?? ''}',
    attacherName: attacherName,
    registrantMoves:
        machine['userId'] != null && machine['userId'] == attacher['id'],
    me: w.client.user?.id,
    directory: directory,
    handOver: handOver,
  );
  return raftFormRoute<void>(context, builder: (_) => dialog);
}

class _HandOverDialog extends StatefulWidget {
  const _HandOverDialog({
    required this.computerName,
    required this.serverSlug,
    required this.attacherUserId,
    required this.attacherName,
    required this.registrantMoves,
    required this.me,
    required this.directory,
    required this.handOver,
  });

  final String computerName, serverSlug, attacherUserId, attacherName;
  final bool registrantMoves;
  final String? me;
  final WorkspaceEntityDirectory directory;
  final Future<void> Function(String toUserId) handOver;

  @override
  State<_HandOverDialog> createState() => _HandOverDialogState();
}

class _HandOverDialogState extends State<_HandOverDialog> {
  String personId = '';

  @override
  void initState() {
    super.initState();
    widget.directory.addListener(_members);
  }

  @override
  void dispose() {
    widget.directory.removeListener(_members);
    super.dispose();
  }

  void _members() {
    if (mounted) setState(() {});
  }

  /// The server's rule (computerHandoverService designeeEligible): not a
  /// Guest, may attach a Computer here, not who attached it.
  List<Map<String, dynamic>> get people => [
    for (final m in widget.directory.rows(WorkspaceEntityKind.members))
      if (m['role'] != 'guest' &&
          raftCan(m['role'] as String?, 'registerMachines') &&
          m['userId'] != widget.attacherUserId)
        m,
  ];

  String label(Map<String, dynamic> member) {
    final name = '${member['displayName'] ?? ''}'.isNotEmpty
        ? '${member['displayName']}'
        : '${member['name'] ?? member['userId']}';
    return member['userId'] == widget.me
        ? raftFormat(context, '{name} (you)', {'name': name})
        : name;
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final items = [
      for (final m in people) RaftComboboxItem('${m['userId']}', label(m)),
    ];
    final signIns = widget.me == widget.attacherUserId
        ? raftFormat(
            context,
            'Your Claude and Codex sign-ins on {computer} stay in use there after the handover: sign out of them on that machine.',
            {'computer': widget.computerName},
          )
        : raftFormat(
            context,
            "{name}'s Claude and Codex sign-ins on {computer} stay in use there after the handover. Raft tells {name} to sign out of them on that machine.",
            {'computer': widget.computerName, 'name': widget.attacherName},
          );
    return RaftFormDialog(
      key: const ValueKey('hand-over-computer-dialog'),
      title: 'Hand over this Computer',
      fields: const [],
      submitLabel: 'Hand over',
      busyLabel: 'Handing over…',
      submitEnabled: personId.isNotEmpty,
      errorContent: (context, error) => const RaftBanner(
        key: ValueKey('hand-over-failed'),
        status: RaftBannerRecipeStatus.warning,
        size: RaftBannerRecipeSize.sm,
        description: "Couldn't hand over this Computer. Check who you chose and try again.",
      ),
      extra: RaftGapColumn(
        gap: RaftSpace.x4,
        children: [
          Text(
            widget.computerName,
            key: const ValueKey('hand-over-computer-name'),
            style: t.scale(
              RaftTypeScale.callout,
              weight: FontWeight.w600,
              color: t.ui.foreground,
            ),
          ),
          RaftField(
            label: raftText(context, 'Hand over to'),
            child: RaftUnsavedGuardIgnore(
              child: RaftAgentCombobox(
                key: const ValueKey('hand-over-person'),
                label: 'Hand over to',
                semanticLabel: raftText(context, 'Hand over to'),
                emptyLabel: 'No owner or admin matches',
                placeholder: raftText(context, 'Choose an owner or admin'),
                value: personId,
                items: items,
                onSelected: (id) => setState(() => personId = id),
              ),
            ),
          ),
          RaftBanner(
            key: const ValueKey('hand-over-how'),
            status: RaftBannerRecipeStatus.info,
            size: RaftBannerRecipeSize.sm,
            glyph: RaftGlyph.info,
            live: false,
            description: raftFormat(
              context,
              'It will be attached by them once they run raft-computer handover accept /{slug} on that machine and sign in with their own account, within 24 hours. Until then, nothing changes.',
              {'slug': widget.serverSlug},
            ),
          ),
          if (widget.registrantMoves)
            const RaftBanner(
              key: ValueKey('hand-over-registrant'),
              status: RaftBannerRecipeStatus.info,
              size: RaftBannerRecipeSize.sm,
              glyph: RaftGlyph.info,
              live: false,
              description: "This machine is registered to the person who attached it, so it becomes registered to the new person too: they can then delete this Computer, they hold adoption rights on it, its old machine key, if it had one, is retired and stays refused, it appears in their legacy machines list, and they are the person named to ask when someone can't view an agent's context on it.",
            ),
          RaftBanner(
            key: const ValueKey('hand-over-sign-ins'),
            status: RaftBannerRecipeStatus.warning,
            size: RaftBannerRecipeSize.sm,
            glyph: RaftGlyph.alertTriangle,
            live: false,
            description: signIns,
          ),
        ],
      ),
      onSubmit: (_) => widget.handOver(personId),
    );
  }
}
