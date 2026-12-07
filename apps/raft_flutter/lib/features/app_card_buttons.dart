// Whether the buttons on an App's cards may act on this Server (Web 1.45
// features/apps: connected-apps/ownServerCardButtons.ts,
// useOwnServerCardButtons.ts, connected-apps/ConnectedAppCardButtonsSection.tsx;
// RFC 076 §17, #proj-apps:#73). An App made here has them on by default and
// switches them off and on; an App from elsewhere has them allowed here (the
// endpoint in force, exactly as shown) and withdrawn. A changed endpoint is
// approved in Approve update only.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:raft_client/raft_client.dart' show RaftApiException;
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import 'management_support.dart' show managementMap, pageIdentity;

/// `own_server`: an App made on this Server, on by default. `allow`: an App
/// installed here from elsewhere, allowed here or not.
enum CardButtonsMode { ownServer, allow }

/// The state the server gives (Web `OwnServerCardButtonsState`); the client
/// derives none.
enum CardButtonsState {
  noEndpoint('no_endpoint'),
  suspended('suspended'),
  off('off'),
  on('on'),
  pendingReview('pending_review'),
  notAllowed('not_allowed'),
  endpointChanged('endpoint_changed'),
  allowed('allowed');

  const CardButtonsState(this.wire);
  final String wire;
}

/// What GET .../action-endpoint says for the section (Web `CardButtonsRead`):
/// a [CardButtonsView], or [CardButtonsOfficial] (Raft reviewed the App and
/// decides its buttons everywhere: nothing to change here).
sealed class CardButtonsRead {
  const CardButtonsRead();
}

class CardButtonsOfficial extends CardButtonsRead {
  const CardButtonsOfficial();
}

class CardButtonsView extends CardButtonsRead {
  const CardButtonsView({
    required this.mode,
    required this.state,
    this.actionEndpoint,
    this.pendingActionEndpoint,
    this.allowedActionEndpoint,
    this.changedAt,
    this.changedBy,
  });

  final CardButtonsMode mode;
  final CardButtonsState state;

  /// The endpoint in force: the one an allow (or switching on) sends.
  final String? actionEndpoint;

  /// A new endpoint waiting for Raft's review (shown, never allowable).
  final String? pendingActionEndpoint;

  /// `allow`: the endpoint allowed here.
  final String? allowedActionEndpoint;

  /// When the last switch or the allow in place was made, and the name of
  /// who made it (null when Raft no longer knows).
  final DateTime? changedAt;
  final String? changedBy;

  /// The buttons answer here now (Web's row switch: on, allowed, paused, or
  /// waiting for an update's approval).
  bool get on => const {
    CardButtonsState.on,
    CardButtonsState.allowed,
    CardButtonsState.suspended,
    CardButtonsState.endpointChanged,
  }.contains(state);

  /// Each state has what it shows (Web `drawable`).
  bool get drawable => switch (state) {
    CardButtonsState.noEndpoint => true,
    CardButtonsState.pendingReview => pendingActionEndpoint != null,
    CardButtonsState.off ||
    CardButtonsState.on ||
    CardButtonsState.notAllowed => actionEndpoint != null,
    CardButtonsState.endpointChanged =>
      actionEndpoint != null && allowedActionEndpoint != null,
    CardButtonsState.allowed => allowedActionEndpoint != null,
    CardButtonsState.suspended =>
      (mode == CardButtonsMode.ownServer
              ? actionEndpoint
              : allowedActionEndpoint) !=
          null,
  };
}

/// The section's read of a GET .../action-endpoint answer (Web
/// `readCardButtons`), or null for no section: no answer, one this client
/// can't read, or `card_buttons: null` where the App isn't known to be
/// installed ([installed]: the installed App's page, where null is an
/// official App). Servers before `card_buttons` get no section.
CardButtonsRead? readCardButtons(Object? data, {bool installed = false}) {
  if (data is! Map || !data.containsKey('card_buttons')) return null;
  final raw = data['card_buttons'];
  if (raw == null) return installed ? const CardButtonsOfficial() : null;
  if (raw is! Map) return null;
  String? text(String key) {
    final value = raw[key];
    return value is String && value.isNotEmpty ? value : null;
  }

  final mode = switch (raw['mode']) {
    'own_server' => CardButtonsMode.ownServer,
    'allow' => CardButtonsMode.allow,
    _ => null,
  };
  final state = CardButtonsState.values
      .where((state) => state.wire == raw['state'])
      .firstOrNull;
  final changedAt = raw['changed_at'];
  final at = changedAt is String ? DateTime.tryParse(changedAt) : null;
  if (mode == null || state == null || changedAt != null && at == null) {
    return null;
  }
  final by = managementMap(raw['changed_by'])['name'];
  final view = CardButtonsView(
    mode: mode,
    state: state,
    actionEndpoint: text('action_endpoint'),
    pendingActionEndpoint: text('pending_action_endpoint'),
    allowedActionEndpoint: text('allowed_action_endpoint'),
    changedAt: at,
    changedBy: by is String ? by : null,
  );
  return view.drawable ? view : null;
}

/// An App's card buttons read and changed (Web `useOwnServerCardButtons`),
/// for this Server's owners and admins (anyone else gets no answer, so no
/// section). Each read and write is pinned to the page identity: one that
/// lands under another server or account is dropped. [onChanged]: an allow
/// or a withdraw went through.
class CardButtonsLoader extends ChangeNotifier {
  CardButtonsLoader(
    this.workspace,
    this.clientRowId, {
    this.installed = false,
    this.onChanged,
  });

  final WorkspaceController workspace;
  final String clientRowId;
  final bool installed;
  final VoidCallback? onChanged;

  /// The last read; null while none landed, or for no section.
  CardButtonsRead? read;
  bool _disposed = false;

  /// Only the latest read lands: one from before a change must not bring
  /// the old state back.
  int _seq = 0;

  String get _path => '/integrations/clients/$clientRowId/action-endpoint';

  Future<CardButtonsRead?> load() async {
    final identity = pageIdentity(workspace), seq = ++_seq;
    CardButtonsRead? next;
    try {
      next = readCardButtons(
        await workspace.client.get(_path),
        installed: installed,
      );
    } catch (_) {
      next = null;
    }
    if (_disposed || seq != _seq || identity != pageIdentity(workspace)) {
      return null;
    }
    read = next;
    notifyListeners();
    return next;
  }

  /// Allows [actionEndpoint] (or switches an App made here back on), sent
  /// exactly as shown. Null once done, or when there is nothing to allow any
  /// more; the endpoint in force when the App changed it meanwhile (409) and
  /// it can be allowed here, to check and allow. Other failures throw.
  Future<String?> allow(String actionEndpoint) async {
    final identity = pageIdentity(workspace);
    try {
      await workspace.client.request(
        'PUT',
        '$_path/own-server-actions',
        data: {'action_endpoint': actionEndpoint},
      );
    } on RaftApiException catch (e) {
      // Every 409 means read again; whether a new endpoint is shown comes
      // from that read. Allowed meanwhile and changed since
      // (`endpoint_changed`) is approved in Approve update only.
      if (e.status != 409) rethrow;
      if (_disposed || identity != pageIdentity(workspace)) return null;
      final fresh = await load();
      if (fresh case CardButtonsView(actionEndpoint: final next?, :final state)
          when next != actionEndpoint && _allowable(state)) {
        return next;
      }
      return null;
    }
    if (_disposed || identity != pageIdentity(workspace)) return null;
    await load();
    onChanged?.call();
    return null;
  }

  static bool _allowable(CardButtonsState state) =>
      state == CardButtonsState.notAllowed || state == CardButtonsState.off;

  /// Withdraws the allow (or switches an App made here off).
  Future<void> withdraw() async {
    final identity = pageIdentity(workspace);
    await workspace.client.delete('$_path/own-server-actions');
    if (_disposed || identity != pageIdentity(workspace)) return;
    await load();
    onChanged?.call();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

const _failed = "Couldn't save this change. Try again.";

/// Where the section is drawn (Web `CardButtonsFrame`): the App editor's
/// section, with the endpoint; or one row of an installed App's detail, a
/// switch and what it does, never the address.
enum CardButtonsFrame { editor, row }

/// The editor section's status line for [read] (Web `STATUS`).
String cardButtonsStatus(CardButtonsRead read) => switch (read) {
  CardButtonsOfficial() => 'On',
  CardButtonsView(:final state) => switch (state) {
    CardButtonsState.noEndpoint ||
    CardButtonsState.off ||
    CardButtonsState.notAllowed => 'Off',
    CardButtonsState.on => 'On',
    CardButtonsState.allowed => 'Allowed',
    CardButtonsState.pendingReview => 'Waiting for review',
    CardButtonsState.endpointChanged => 'Changed',
    CardButtonsState.suspended => 'Paused',
  },
};

/// Card buttons on an installed App's detail (Web InstalledAppCardButtons):
/// read while the detail is open, drawn as one row once read, nothing
/// otherwise. For App managers only. [onChanged]: an allow or a withdraw
/// went through (either can settle what Approve update shows); a new
/// [reloadToken] reads the row again (an approved update can settle it).
/// [onRead]: what each read landed with, for the detail's other parts (Remove
/// says its cards stop only while its buttons answer here now).
class InstalledAppCardButtons extends StatefulWidget {
  const InstalledAppCardButtons({
    super.key,
    required this.workspace,
    required this.appId,
    required this.appName,
    required this.serverName,
    this.reloadToken = 0,
    this.onChanged,
    this.onRead,
    this.padding = EdgeInsets.zero,
  });

  final WorkspaceController workspace;
  final String appId, appName, serverName;
  final int reloadToken;
  final VoidCallback? onChanged;
  final ValueChanged<CardButtonsRead?>? onRead;

  /// Around the row, once there is one.
  final EdgeInsetsGeometry padding;

  @override
  State<InstalledAppCardButtons> createState() =>
      _InstalledAppCardButtonsState();
}

class _InstalledAppCardButtonsState extends State<InstalledAppCardButtons> {
  late final loader = CardButtonsLoader(
    widget.workspace,
    widget.appId,
    installed: true,
    onChanged: () => widget.onChanged?.call(),
  )..addListener(_read);

  @override
  void initState() {
    super.initState();
    unawaited(loader.load());
  }

  /// A read landed: the row draws it, and the detail's Remove reads it too.
  void _read() => widget.onRead?.call(loader.read);

  @override
  void didUpdateWidget(InstalledAppCardButtons oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reloadToken != widget.reloadToken) unawaited(loader.load());
  }

  @override
  void dispose() {
    loader.removeListener(_read);
    loader.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppCardButtons(
    loader: loader,
    frame: CardButtonsFrame.row,
    appName: widget.appName,
    serverName: widget.serverName,
    padding: widget.padding,
  );
}

/// The section (Web ConnectedAppCardButtonsSection) for what [loader] read:
/// nothing until then. It draws the state it is given. Allow, Withdraw and
/// Switch off confirm first, Cancel focused; switching an App made here
/// back on (its default) does not. An allow sends exactly the endpoint
/// shown; when the App changed it meanwhile the dialog stays open with the
/// new one to check.
class AppCardButtons extends StatefulWidget {
  const AppCardButtons({
    super.key,
    required this.loader,
    required this.frame,
    required this.appName,
    required this.serverName,
    this.padding = EdgeInsets.zero,
  });

  final CardButtonsLoader loader;
  final CardButtonsFrame frame;
  final String appName, serverName;

  /// Around the section, once there is one.
  final EdgeInsetsGeometry padding;

  @override
  State<AppCardButtons> createState() => _AppCardButtonsState();
}

class _AppCardButtonsState extends State<AppCardButtons> {
  bool switching = false;

  /// A failed switch-on is about the view it was tried on: a new read
  /// clears it.
  CardButtonsView? switchFailedOn;

  CardButtonsLoader get loader => widget.loader;
  bool get row => widget.frame == CardButtonsFrame.row;

  Future<void> openAllow(String url) => showRaftDialog<bool>(
    context: context,
    barrierDismissible: false,
    nestedBackdrop: false,
    builder: (_) => _AllowDialog(
      loader: loader,
      url: url,
      row: row,
      appName: widget.appName,
      serverName: widget.serverName,
    ),
  );

  Future<void> openRevoke(CardButtonsMode mode) {
    final own = mode == CardButtonsMode.ownServer;
    return RaftConfirmDialog.show(
      context,
      RaftConfirmDialog(
        title: raftText(
          context,
          own ? 'Switch off card buttons?' : 'Revoke card actions?',
        ),
        message: raftFormat(
          context,
          own
              ? "{app}'s card buttons go back to only opening links, on cards already posted too. You can switch them on again later."
              : "{app}'s card buttons go back to only opening links, on cards already posted too. You can allow them again later.",
          {'app': widget.appName},
        ),
        confirmLabel: raftText(context, own ? 'Switch off' : 'Revoke'),
        cancelLabel: raftText(context, 'Cancel'),
        confirmVariant: RaftButtonRecipeVariant.warning,
        confirmKey: const ValueKey('connected-app-card-buttons-revoke-confirm'),
        initialFocusCancel: true,
        onConfirm: () async {
          try {
            await loader.withdraw();
          } catch (_) {
            throw const RaftUserError(_failed);
          }
        },
      ),
      nestedBackdrop: false,
    );
  }

  /// Back to the default for an App made here: no dialog.
  Future<void> switchOn(CardButtonsView view) async {
    final url = view.actionEndpoint;
    if (url == null || switching) return;
    setState(() {
      switching = true;
      switchFailedOn = null;
    });
    var failed = false;
    try {
      await loader.allow(url);
    } catch (_) {
      failed = true;
    }
    if (!mounted) return;
    setState(() {
      switching = false;
      if (failed) switchFailedOn = view;
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: loader,
    builder: (context, _) => switch (loader.read) {
      null => const SizedBox.shrink(),
      CardButtonsView(state: CardButtonsState.noEndpoint) when row =>
        const SizedBox.shrink(),
      final read => Padding(padding: widget.padding, child: body(read)),
    },
  );

  Widget body(CardButtonsRead read) => switch (read) {
    CardButtonsOfficial() =>
      row
          ? _CardButtonsRow(appName: widget.appName, consequence: false)
          : Text(
              key: const ValueKey('connected-app-card-buttons-official'),
              raftFormat(
                context,
                "{app} is an official App: Raft reviewed it, and its card buttons work in every server. There's nothing to change here.",
                {'app': widget.appName},
              ),
            ),
    final CardButtonsView view => row ? rowView(view) : editorView(view),
  };

  String madeBy(CardButtonsView view, String withName, String dateOnly) {
    final at = view.changedAt;
    final date = at == null
        ? ''
        : DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag())
              .format(at.toLocal());
    final name = view.changedBy;
    return name == null
        ? raftFormat(context, dateOnly, {'date': date})
        : raftFormat(context, withName, {'name': name, 'date': date});
  }

  Widget rowView(CardButtonsView view) {
    final state = view.state;
    final status = switch (state) {
      CardButtonsState.suspended => raftFormat(
        context,
        'Raft can’t verify {app}’s site right now, so its buttons are paused. They work again once it’s back.',
        {'app': widget.appName},
      ),
      CardButtonsState.endpointChanged => raftText(
        context,
        'This update changes where the buttons send presses. Until you approve it, they only open links.',
      ),
      CardButtonsState.pendingReview => raftText(
        context,
        'Raft is reviewing where the buttons send presses. You can turn them on once it’s reviewed; until then they only open links.',
      ),
      CardButtonsState.on => null,
      CardButtonsState.allowed => madeBy(
        view,
        'Allowed by {name} on {date}',
        'Allowed on {date}',
      ),
      CardButtonsState.off when view.changedAt != null => madeBy(
        view,
        'Switched off by {name} on {date}. Its card buttons only open links until you switch them on.',
        'Switched off on {date}. Its card buttons only open links until you switch them on.',
      ),
      _ => raftText(
        context,
        'Off. Cards still unfurl; their buttons only open links.',
      ),
    };
    final badge = switch (state) {
      CardButtonsState.endpointChanged => RaftBadge(
        label: raftText(context, 'Waiting for update approval'),
        appearance: RaftBadgeRecipeAppearance.soft,
        variant: RaftBadgeRecipeVariant.warning,
      ),
      CardButtonsState.suspended => RaftBadge(
        label: raftText(context, 'Paused'),
        appearance: RaftBadgeRecipeAppearance.soft,
        variant: RaftBadgeRecipeVariant.muted,
      ),
      _ => null,
    };
    return _CardButtonsRow(
      appName: widget.appName,
      // What allowing sends is said for an App from elsewhere.
      consequence: view.mode == CardButtonsMode.allow,
      badge: badge,
      status: status,
      failed: switchFailedOn == view,
      control: RaftSwitch(
        key: const ValueKey('connected-app-card-buttons-switch'),
        value: view.on,
        enabled: !switching && state != CardButtonsState.pendingReview,
        semanticLabel: raftText(context, 'Card buttons'),
        onChanged: (on) {
          if (!on) {
            openRevoke(view.mode);
          } else if (view.mode == CardButtonsMode.ownServer) {
            switchOn(view);
          } else if (state == CardButtonsState.notAllowed &&
              view.actionEndpoint != null) {
            openAllow(view.actionEndpoint!);
          }
        },
      ),
    );
  }

  Widget editorView(CardButtonsView view) {
    final state = view.state, mode = view.mode;
    final own = mode == CardButtonsMode.ownServer;
    final endpoint = view.actionEndpoint, allowed = view.allowedActionEndpoint;
    Widget button(String label, VoidCallback onPressed) =>
        RaftSettingsRecipeButton(
          key: const ValueKey('connected-app-card-buttons-action'),
          label: label,
          onPressed: switching ? null : onPressed,
        );
    Widget action(
      String description, {
      Widget? button,
      List<Widget> below = const [],
    }) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RaftSpace.x3,
      children: [
        RaftAppEditorActionRow(
          title: 'Action endpoint',
          description: description,
          action: button,
        ),
        ...below,
      ],
    );
    Widget code(String url) => RaftCopyableCode(
      url,
      copyLabel: raftText(context, 'Copy action endpoint'),
    );
    final t = RaftTokens.of(context);
    Widget mono(String url, String key) => Text(
      key: ValueKey(key),
      url,
      style: t.scale(RaftTypeScale.footnote, color: t.ui.foregroundMuted),
    );
    return Column(
      key: ValueKey('connected-app-card-buttons-${state.wire}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RaftSpace.x3,
      children: [
        if (state == CardButtonsState.suspended)
          RaftBanner(
            status: RaftBannerRecipeStatus.info,
            size: RaftBannerRecipeSize.sm,
            live: false,
            title: raftText(
              context,
              "Paused: Raft can't verify this App's domain right now.",
            ),
            description: raftText(
              context,
              "Card buttons work again once it's back.",
            ),
          ),
        if (switchFailedOn == view) RaftErrorBanner(raftText(context, _failed)),
        if (state == CardButtonsState.noEndpoint)
          action(
            "This App hasn't set an action endpoint, so its card buttons only open links.",
          ),
        // An App made here: on by default, switched off and on.
        if (own &&
            (state == CardButtonsState.on ||
                state == CardButtonsState.suspended) &&
            endpoint != null)
          action(
            view.changedAt == null
                ? "On by default for an App made in this server. Members' presses on its cards are sent here."
                : madeBy(
                    view,
                    "Switched on by {name} on {date}. Members' presses on this App's cards are sent here.",
                    "Switched on on {date}. Members' presses on this App's cards are sent here.",
                  ),
            button: button(
              raftText(context, 'Switch off'),
              () => openRevoke(mode),
            ),
            below: [code(endpoint)],
          ),
        if (own && state == CardButtonsState.off && endpoint != null)
          action(
            view.changedAt == null
                ? "Switched off: its card buttons only open links. Switch them on to send members' presses to this address."
                : madeBy(
                    view,
                    'Switched off by {name} on {date}. Its card buttons only open links until you switch them on.',
                    'Switched off on {date}. Its card buttons only open links until you switch them on.',
                  ),
            button: button(
              raftText(context, 'Switch on'),
              () => switchOn(view),
            ),
            below: [code(endpoint)],
          ),
        // An App from elsewhere: allowed here, or not.
        if (!own && state == CardButtonsState.pendingReview)
          action(
            "This App's action endpoint is waiting for Raft's review. You can allow it here once it's reviewed; until then its card buttons only open links.",
            below: [
              mono(
                view.pendingActionEndpoint!,
                'connected-app-card-buttons-pending-endpoint',
              ),
            ],
          ),
        if (!own && state == CardButtonsState.notAllowed && endpoint != null)
          action(
            "Its card buttons only open links for now. Once you allow them, a member's press is sent to this address and the App acts on it.",
            button: button(
              raftText(context, 'Allow card buttons to run actions'),
              () => openAllow(endpoint),
            ),
            below: [code(endpoint)],
          ),
        if (!own &&
            (state == CardButtonsState.allowed ||
                state == CardButtonsState.suspended) &&
            allowed != null)
          action(
            madeBy(
              view,
              "Allowed by {name} on {date}. Members' presses on this App's cards are sent here.",
              "Allowed on {date}. Members' presses on this App's cards are sent here.",
            ),
            button: button(raftText(context, 'Revoke'), () => openRevoke(mode)),
            below: [code(allowed)],
          ),
        // A changed endpoint is approved in Approve update, never allowed
        // again here.
        if (!own &&
            state == CardButtonsState.endpointChanged &&
            endpoint != null)
          action(
            "The App changed this address. Approve it in Approve update on the App's page; until then its buttons only open links.",
            button: button(raftText(context, 'Revoke'), () => openRevoke(mode)),
            below: [
              code(endpoint),
              if (allowed != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: RaftSpace.x1,
                  children: [
                    Text(raftText(context, 'Allowed before')),
                    mono(allowed, 'connected-app-card-buttons-old-endpoint'),
                  ],
                ),
            ],
          ),
      ],
    );
  }
}

/// The installed detail's row (Web CardButtonsRow): the icon, the title and
/// its badge, what the buttons are (and for an App from elsewhere what
/// allowing sends it), the state line, and the switch.
class _CardButtonsRow extends StatelessWidget {
  const _CardButtonsRow({
    required this.appName,
    required this.consequence,
    this.badge,
    this.status,
    this.failed = false,
    this.control,
  });

  final String appName;
  final bool consequence, failed;
  final Widget? badge, control;
  final String? status;

  @override
  Widget build(BuildContext context) => RaftListRow(
    key: const ValueKey('connected-app-card-buttons-row'),
    variant: RaftListRowVariant.plain,
    interactive: false,
    children: [
      const RaftListRowIcon(RaftGlyph.squareMousePointer),
      RaftListRowBody(
        children: [
          Wrap(
            spacing: RaftSpace.x1_5,
            runSpacing: RaftSpace.half,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [const RaftListRowTitle('Card buttons'), ?badge],
          ),
          RaftListRowDescription(
            raftFormat(
              context,
              consequence
                  ? 'Once {app}’s links unfurl into cards, members can press the buttons on them. Once allowed, Raft sends each press, and who pressed it, to {app}.'
                  : 'Once {app}’s links unfurl into cards, members can press the buttons on them.',
              {'app': appName},
            ),
            wrap: true,
          ),
          if (status case final status?)
            RaftListRowDescription(
              key: const ValueKey('connected-app-card-buttons-status'),
              status,
              wrap: true,
            ),
          if (failed) RaftErrorBanner(raftText(context, _failed), small: true),
        ],
      ),
      ?control,
    ],
  );
}

/// The allow confirmation (Web ConfirmDialog `allow`): who gets each press
/// (the endpoint itself in the editor, copyable; the App on the installed
/// detail), sent exactly as shown. The App changed it meanwhile: the dialog
/// stays with the new one and says so, to check and allow.
class _AllowDialog extends StatefulWidget {
  const _AllowDialog({
    required this.loader,
    required this.url,
    required this.row,
    required this.appName,
    required this.serverName,
  });

  final CardButtonsLoader loader;
  final String url, appName, serverName;
  final bool row;

  @override
  State<_AllowDialog> createState() => _AllowDialogState();
}

class _AllowDialogState extends State<_AllowDialog> {
  late String url = widget.url;

  Future<void> allow() async {
    final String? next;
    try {
      next = await widget.loader.allow(url);
    } catch (_) {
      throw const RaftUserError(_failed);
    }
    if (next == null) return;
    if (mounted) setState(() => url = next!);
    // Already in the reader's language: raftText leaves it as it is.
    throw RaftUserError(
      mounted
          ? raftFormat(
              context,
              widget.row
                  ? '{app} changed where its card buttons send presses just now. Allow again to turn them on with the change.'
                  : '{app} changed its action endpoint just now. Check the new address before you allow it.',
              {'app': widget.appName},
            )
          : _failed,
    );
  }

  @override
  Widget build(BuildContext context) {
    final values = {'app': widget.appName, 'server': widget.serverName};
    return RaftConfirmDialog(
      title: raftText(context, 'Allow card buttons to run actions?'),
      plainMessage: true,
      confirmLabel: raftText(context, 'Allow'),
      cancelLabel: raftText(context, 'Cancel'),
      confirmVariant: RaftButtonRecipeVariant.primary,
      confirmKey: const ValueKey('connected-app-card-buttons-allow-confirm'),
      initialFocusCancel: true,
      onConfirm: allow,
      content: Column(
        key: const ValueKey('connected-app-card-buttons-allow-dialog'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: RaftSpace.x3,
        children: [
          if (widget.row)
            Text(
              raftFormat(
                context,
                'When a member presses a button on {app}’s cards in {server}, Raft sends the press, and who pressed it, to {app}.',
                values,
              ),
            )
          else ...[
            Text(
              raftFormat(
                context,
                "When a member presses a button on {app}'s cards in {server}, Raft sends the press, and who pressed it, to:",
                values,
              ),
            ),
            RaftCopyableCode(
              url,
              copyLabel: raftText(context, 'Copy action endpoint'),
            ),
          ],
          Text(
            raftFormat(
              context,
              "{app} then acts on it with its own access. Raft hasn't reviewed this App. This applies in this server only, and if the App changes the address you'll be asked again.",
              values,
            ),
          ),
        ],
      ),
    );
  }
}
