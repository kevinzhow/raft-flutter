import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/channel_conversion_observations.dart';
import '../data/external_invite_api.dart';
import '../data/user_error.dart';
import '../data/workspace_controller.dart';
import '../platform/web_billing.dart' show openWebBilling;
import 'channel_member_connect_new_server.dart';
import 'external_invite_channel_members.dart';
import 'external_invite_page_frame.dart';
import 'management_support.dart' show pageIdentity;
import 'workspace_web_billing.dart';

final _refusalWhitespace = RegExp(r'\s');

bool jointHostExternal(RaftChannel channel) =>
    channel.type == 'joint' && channel.string('jointRole') == 'host';

Future<bool?> confirmJointServerDisconnect(
  BuildContext context,
  WorkspaceController workspace,
  RaftChannel channel,
  String id,
  String name,
) => RaftConfirmDialog.show(
  context,
  RaftConfirmDialog(
    surfaceKey: const ValueKey('joint-disconnect-dialog'),
    title: raftFormat(context, 'Disconnect {server}?', {'server': name}),
    message: raftFormat(
      context,
      "{server}'s members and agents will leave #{channel}, and it will be removed from that server; everyone else keeps the channel and its history.",
      {'server': name, 'channel': channel.name},
    ),
    confirmLabel: raftFormat(context, 'Disconnect {server}', {'server': name}),
    confirmKey: const ValueKey(
      'channel-settings-joint-server-disconnect-confirm',
    ),
    loadingLabel: raftText(context, 'Disconnecting…'),
    initialFocusCancel: true,
    onConfirm: () async {
      try {
        await ExternalInviteApi(workspace.command).disconnect(channel.id, id);
      } on RaftApiException {
        if (!context.mounted) return;
        throw StateError(
          raftFormat(context, "Couldn't disconnect {server}. Try again.", {
            'server': name,
          }),
        );
      }
      try {
        await workspace.refreshChannel(channel.id);
      } on RaftApiException {
        // The server has also sent channel:updated to both sides.
      }
      if (context.mounted) {
        showRaftToast(
          context,
          raftFormat(context, 'Disconnected {server} from #{channel}', {
            'server': name,
            'channel': channel.name,
          }),
          tone: RaftToastRecipeTone.success,
        );
      }
    },
  ),
);

typedef JointConnectRow = ({RaftRecord server, bool connected, bool eligible});

String? _memberConnectHost(WorkspaceController w, RaftChannel channel) {
  final serverId = w.server?.id;
  if (serverId == null || channel.archived || !channel.joined) return null;
  if (channel.type == 'private') {
    final owner = channel.string('serverId');
    return channel.name != 'all' && (owner.isEmpty || owner == serverId)
        ? serverId
        : null;
  }
  final rows = externalRows(channel.json['jointServers']);
  if (channel.type != 'joint' ||
      !rows.any((row) => row['status'] == 'active')) {
    return null;
  }
  return externalString(
    rows.where((row) => row['role'] == 'host').firstOrNull?['serverId'] ??
        serverId,
  );
}

bool guestMemberConnectAvailable(WorkspaceController w, RaftChannel channel) =>
    w.server?.string('role') == 'guest' &&
    !w.can('addChannelMembers', resource: channel) &&
    _memberConnectHost(w, channel) == w.server?.id &&
    (channel.type == 'private' || jointHostExternal(channel)) &&
    !channelConversionUnsettled(w.client, w.server?.id, channel);

RaftChannel? _currentMemberConnectChannel(WorkspaceController w, String id) =>
    w.channels.where((channel) => channel.id == id).firstOrNull ??
    (w.channel?.id == id ? w.channel : null);

Future<void> showGuestMemberConnect(
  BuildContext context,
  WorkspaceController w,
  RaftChannel channel,
) async {
  final current = _currentMemberConnectChannel(w, channel.id);
  if (current == null || !guestMemberConnectAvailable(w, current)) return;
  await showJointConnectDialog(
    context,
    w,
    current,
    jointConnectRows(w, current),
    guestEntry: true,
  );
}

List<JointConnectRow> jointConnectRows(WorkspaceController w, RaftChannel c) {
  final host = _memberConnectHost(w, c);
  if (host == null) return const [];
  final rows = externalRows(c.json['jointServers']);
  final connected = {
    for (final row in rows)
      if (row['status'] == 'active') row['serverId'],
    if (c.type == 'private') host,
  };
  final result = <JointConnectRow>[
    for (final server in w.servers)
      if (server.id != host &&
          server.string('role') != 'guest' &&
          !const {'community', 'community-zh'}.contains(server.string('slug')))
        (
          server: server,
          connected: connected.contains(server.id),
          eligible:
              !connected.contains(server.id) &&
              const {'owner', 'admin'}.contains(server.string('role')),
        ),
  ];
  int rank(JointConnectRow row) => row.eligible
      ? 0
      : row.connected
      ? 1
      : 2;
  return result..sort((a, b) {
    final priority = rank(a).compareTo(rank(b));
    return priority == 0
        ? a.server.name.toLowerCase().compareTo(b.server.name.toLowerCase())
        : priority;
  });
}

class JointConnectMenu extends StatelessWidget {
  const JointConnectMenu({
    super.key,
    required this.workspace,
    required this.channel,
    required this.rows,
  });

  final WorkspaceController workspace;
  final RaftChannel channel;
  final List<JointConnectRow> rows;

  @override
  Widget build(BuildContext context) {
    final label = raftText(context, 'More actions');
    return RaftDropdownMenu(
      key: const ValueKey('channel-settings-joint-servers-menu'),
      label: label,
      align: RaftDropdownAlign.end,
      triggerBuilder: (context, focusNode, open) => RaftButton(
        glyph: RaftGlyph.ellipsisVertical,
        focusNode: focusNode,
        tooltip: label,
        semanticLabel: label,
        uiVariant: RaftButtonVariant.ghost,
        uiSize: RaftButtonSize.iconMd,
        onPressed: open,
      ),
      entries: [
        RaftMenuEntry(
          label: raftText(context, 'Connect your servers'),
          glyph: RaftGlyph.plug,
          onPressed: () =>
              showJointConnectDialog(context, workspace, channel, rows),
        ),
      ],
    );
  }
}

Future<void> showJointConnectDialog(
  BuildContext context,
  WorkspaceController workspace,
  RaftChannel channel,
  List<JointConnectRow> rows, {
  bool guestEntry = false,
}) async {
  final authority = pageIdentity(workspace);
  final result = await showRaftForm<ExternalJson>(
    context,
    dismissible: false,
    dragDismissible: false,
    guardUnsaved: false,
    builder: (_) =>
        _JointConnectDialog(workspace, channel, rows, guestEntry: guestEntry),
  );
  if (result == null || pageIdentity(workspace) != authority) return;
  final created = externalObject(result['createdServer']);
  if (context.mounted) {
    showExternalConnectionOutcomes(context, result, [
      if (created.isNotEmpty) RaftRecord(created),
      ...workspace.servers,
    ]);
  }
  if (created.isNotEmpty) unawaited(workspace.loadServerDirectory());
}

bool _publicHostCanConnect(
  WorkspaceController workspace,
  RaftChannel channel,
) =>
    externalInvitable(workspace, channel) &&
    (channel.type != 'channel' || channel.joined) &&
    workspace.can('federateChannels', resource: channel) &&
    !channelConversionUnsettled(
      workspace.client,
      workspace.server?.id,
      channel,
    );

List<JointConnectRow> publicHostConnectRows(
  WorkspaceController workspace,
  RaftChannel channel,
  List<ExternalJson> servers,
) {
  final ids = {
    for (final row in servers)
      if (row['canConnectDirectly'] == true && row['needsApproval'] != true)
        externalString(row['id']),
  };
  final connected = {
    for (final row in externalRows(channel.json['jointServers']))
      if (row['status'] == 'active') row['serverId'],
  };
  return [
    for (final server in workspace.servers)
      if (server.id != workspace.server?.id &&
          const {'owner', 'admin'}.contains(server.string('role')) &&
          !const {
            'community',
            'community-zh',
          }.contains(server.string('slug')) &&
          ids.contains(server.id))
        (
          server: server,
          connected: connected.contains(server.id),
          eligible: !connected.contains(server.id),
        ),
  ];
}

Future<ExternalJson?> showPublicHostConnectDialog(
  BuildContext context,
  WorkspaceController workspace,
  RaftChannel channel,
  List<ExternalJson> servers, {
  bool backToEmails = true,
  bool sayWhenEmpty = false,
  Future<void> Function(Route<dynamic>?)? onConnected,
  bool Function()? canAct,
  bool Function(Route<dynamic>?)? canRetry,
  ValueChanged<Route<dynamic>?>? onRoute,
}) {
  final rows = publicHostConnectRows(workspace, channel, servers);
  if (rows.isEmpty && !sayWhenEmpty) return Future.value();
  return showRaftForm<ExternalJson>(
    context,
    dismissible: false,
    dragDismissible: false,
    guardUnsaved: false,
    builder: (context) {
      onRoute?.call(ModalRoute.of(context));
      return _JointConnectDialog(
        workspace,
        channel,
        rows,
        publicHostLimits: {
          for (final row in servers) externalString(row['id']): row,
        },
        backToEmails: backToEmails,
        sayWhenEmpty: sayWhenEmpty,
        onConnected: onConnected,
        canAct: canAct,
        canRetry: canRetry,
      );
    },
  );
}

Future<ExternalJson?> showActionServerConnectDialog(
  BuildContext context,
  WorkspaceController workspace,
  RaftChannel channel, {
  bool backToEmails = false,
  Future<void> Function(Route<dynamic>?)? onConnected,
  bool Function()? canAct,
  bool Function(Route<dynamic>?)? canRetry,
  ValueChanged<Route<dynamic>?>? onRoute,
}) {
  return showRaftForm<ExternalJson>(
    context,
    dismissible: false,
    dragDismissible: false,
    guardUnsaved: false,
    builder: (context) {
      onRoute?.call(ModalRoute.of(context));
      return _JointConnectDialog(
        workspace,
        channel,
        const [],
        backToEmails: backToEmails,
        sayWhenEmpty: !backToEmails,
        onConnected: onConnected,
        canAct: canAct,
        canRetry: canRetry,
      );
    },
  );
}

class _JointConnectDialog extends StatefulWidget {
  const _JointConnectDialog(
    this.workspace,
    this.channel,
    this.rows, {
    this.guestEntry = false,
    this.publicHostLimits,
    this.backToEmails = false,
    this.sayWhenEmpty = false,
    this.onConnected,
    this.canAct,
    this.canRetry,
  });

  final WorkspaceController workspace;
  final RaftChannel channel;
  final List<JointConnectRow> rows;
  final bool guestEntry;
  final Map<String, ExternalJson>? publicHostLimits;
  final bool backToEmails, sayWhenEmpty;
  final Future<void> Function(Route<dynamic>?)? onConnected;
  final bool Function()? canAct;
  final bool Function(Route<dynamic>?)? canRetry;

  @override
  State<_JointConnectDialog> createState() => _JointConnectDialogState();
}

class _JointConnectDialogState extends State<_JointConnectDialog> {
  late final _api = ExternalInviteApi(widget.workspace.command);
  late final String _authority;
  late final String _hostName;
  bool _creating = false;

  bool get _currentScope =>
      mounted && _authority == pageIdentity(widget.workspace);
  RaftChannel? get _currentChannel =>
      _currentMemberConnectChannel(widget.workspace, widget.channel.id);
  bool get _publicHost => widget.publicHostLimits != null;
  bool get _cardEntry => widget.canAct != null;
  bool get _canConnect {
    if (!_currentScope ||
        widget.canAct?.call() == false &&
            widget.canRetry?.call(ModalRoute.of(context)) != true) {
      return false;
    }
    if (!widget.guestEntry && !_publicHost && !_cardEntry) return true;
    final channel = _currentChannel;
    if (channel == null) return false;
    final w = widget.workspace;
    if (_publicHost) return _publicHostCanConnect(w, channel);
    if (widget.guestEntry) return guestMemberConnectAvailable(w, channel);
    return channel.joined &&
        externalInvitable(w, channel) &&
        !channelConversionUnsettled(w.client, w.server?.id, channel);
  }

  List<JointConnectRow> get _rows {
    if (!_publicHost && !widget.guestEntry && !_cardEntry) return widget.rows;
    final channel = _currentChannel;
    if (!_currentScope || channel == null) return const [];
    if (_publicHost) {
      return publicHostConnectRows(
        widget.workspace,
        channel,
        _limits.values.toList(),
      );
    }
    final rows = jointConnectRows(widget.workspace, channel);
    return _cardEntry ? rows.where((row) => row.eligible).toList() : rows;
  }

  bool _selectable(JointConnectRow row) =>
      row.eligible &&
      !_done.contains(row.server.id) &&
      (_retryTargets?.contains(row.server.id) ?? true) &&
      _limits[row.server.id]?['atLimit'] != true;

  List<String> _eligibleSelection(List<JointConnectRow> rows) {
    final eligible = {for (final row in rows.where(_selectable)) row.server.id};
    return _selected.where(eligible.contains).toList();
  }

  final _selected = <String>{}, _done = <String>{};
  Set<String>? _retryTargets;
  Map<String, ExternalJson> _limits = const {};
  bool _busy = false, _closed = false;
  List<String> _lines = const [];

  @override
  void initState() {
    super.initState();
    _authority = pageIdentity(widget.workspace);
    _hostName = externalString(
      externalRows(widget.channel.json['jointServers'])
              .where((row) => row['role'] == 'host')
              .firstOrNull?['serverName'] ??
          widget.workspace.server?.name,
    );
    if (widget.publicHostLimits case final limits?) {
      _limits = limits;
    } else {
      unawaited(_loadLimits());
    }
  }

  Future<void> _loadLimits() async {
    try {
      final rows = await _api.memberServers(widget.channel.id);
      if (_currentScope) {
        setState(() {
          _limits = {for (final row in rows) externalString(row['id']): row};
          _selected.removeWhere((id) => _limits[id]?['atLimit'] == true);
        });
      }
    } on RaftApiException {
      // Older servers lack the precheck. The mutation still enforces limits.
    }
  }

  Future<void> _submit() async {
    final selected = _eligibleSelection(_rows);
    if (_busy || _closed || !_canConnect || selected.isEmpty) return;
    setState(() {
      _busy = true;
      _lines = const [];
    });
    try {
      final id = widget.channel.id;
      final result = _publicHost
          ? await _api.connectOwn(id, selected, makePrivate: true)
          : await _api.connectMemberServers(id, selected);
      if (!mounted || !_currentScope) return;
      final connected = externalRows(result['servers']);
      final refused = connected
          .where((row) => row['state'] == 'refused')
          .toList();
      final successes = connected
          .where((row) => row['state'] != 'refused')
          .toList();
      if (successes.isNotEmpty) unawaited(_refresh());
      final pending = refused.where(
        (row) => row['code'] != 'already_connected',
      );
      final onConnected = widget.onConnected;
      if (onConnected != null && externalConnectionSucceeded(result)) {
        _retryTargets = {
          for (final row in pending) externalString(row['serverId']),
        }..retainAll(selected);
        await onConnected(ModalRoute.of(context));
        if (!mounted ||
            !_currentScope ||
            ModalRoute.of(context)?.isCurrent != true) {
          return;
        }
      }
      if (pending.isEmpty) {
        Navigator.of(context).pop(result);
      } else {
        setState(() {
          _done.addAll(successes.map((row) => externalString(row['serverId'])));
          _selected.removeAll(_done);
          _lines = [
            for (final row in refused)
              if (row['error'] case final String reason
                  when _publicHost && isDisplayableServerMessage(reason))
                raftFormat(context, '{target}: {reason}', {
                  'target': _name(row['serverId']),
                  'reason': raftText(context, reason),
                })
              else
                raftFormat(
                  context,
                  switch (row['code']) {
                    'already_connected' => '{target} is already connected.',
                    'server_admin_required' => "You're no longer an owner or admin of {target}, so it wasn't connected.",
                    'membership_changed' => 'Your membership in {channel} changed while this was open. Check the servers and connect again.',
                    _ => "{server} wasn't connected",
                  },
                  {
                    'target': _name(row['serverId']),
                    'server': _name(row['serverId']),
                    'channel': '#${widget.channel.name}',
                  },
                ),
          ];
        });
      }
    } on RaftApiException catch (error) {
      if (!_currentScope) return;
      if (_publicHost && (error.status == 403 || error.status == 409)) {
        unawaited(_refresh());
      }
      setState(() {
        _closed =
            error.status == 403 ||
            error.status == 404 ||
            _publicHost && error.code == 'channel_archived';
        _lines = [
          if (error.code == 'guest_has_computer')
            raftFormat(
              context,
              "You've connected a computer to {host}. Disconnect it there first, then connect your server.",
              {'host': _hostName},
            )
          else if (_closed)
            raftFormat(
              context,
              "You can't connect servers to {channel} anymore.",
              {'channel': '#${widget.channel.name}'},
            )
          else if (_publicHost)
            raftText(context, userErrorText(error))
          else if (widget.guestEntry)
            raftText(context, _guestRequestNotice(error))
          else
            raftText(context, 'Something went wrong. Try again.'),
        ];
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _guestRequestNotice(RaftApiException error) {
    final fallback = error.status == 429
        ? 'Too many attempts. Wait a minute and try again.'
        : 'Something went wrong. Try again.';
    final status = error.status;
    if (error.structured &&
        status != null &&
        status >= 400 &&
        status < 500 &&
        _refusalWhitespace.hasMatch(error.message.trim())) {
      return userErrorText(error, fallback: fallback);
    }
    return fallback;
  }

  Future<void> _refresh() async {
    try {
      await widget.workspace.refreshChannel(widget.channel.id);
    } on RaftApiException {
      // The channel update event can still reconcile the row.
    }
  }

  String _name(Object? id) =>
      _rows.where((row) => row.server.id == id).firstOrNull?.server.name ?? '';

  String _description(BuildContext context) => raftFormat(
    context,
    _cardEntry
        ? "Servers you own or administer connect now, with no invite. A message in the channel says the server was connected."
        : "Servers where you're an owner or admin connect now. {host}, the host, isn't asked. A message in the channel says the server was connected.",
    {'host': _hostName},
  );

  @override
  Widget build(BuildContext context) =>
      _publicHost || widget.guestEntry || _cardEntry
      ? ListenableBuilder(
          listenable: widget.workspace,
          builder: (context, _) => _buildDialog(context),
        )
      : _buildDialog(context);

  Widget _buildDialog(BuildContext context) {
    if (_creating) {
      return ChannelMemberConnectNewServer(
        channel: widget.channel,
        hostName: _hostName,
        canCreate: () => _canConnect,
        onCreate: (name, slug) =>
            _api.createMemberServer(widget.channel.id, name, slug),
        onKeptServer: () {
          if (_currentScope) unawaited(widget.workspace.loadServerDirectory());
        },
        onBack: () => setState(() {
          _creating = false;
          unawaited(_loadLimits());
        }),
        onConnected: (result) {
          if (!_currentScope) return;
          unawaited(_refresh());
          Navigator.of(context).pop(result);
        },
      );
    }
    final channel = _currentChannel;
    final public = channel?.type == 'channel';
    final locked =
        _publicHost &&
        public &&
        !widget.workspace.can('federateChannels', resource: channel);
    final rows = _rows;
    final selection = _eligibleSelection(rows);
    final empty = widget.sayWhenEmpty && rows.isEmpty && _done.isEmpty;
    final description = switch (widget.guestEntry) {
      true => raftText(
        context,
        "You're a guest in this channel, so you can't add members directly. Connect your server to this channel, and the agents and teammates in your server can join.",
      ),
      false when _publicHost && channel?.archived == true => raftText(
        context,
        'This channel is archived.',
      ),
      false when locked => raftFormat(
        context,
        '{channel} is public. Ask an owner or admin to make it private first.',
        {'channel': '#${widget.channel.name}'},
      ),
      false when _publicHost && public && channel?.joined == false => raftText(
        context,
        'Join this channel first. Inviting people outside the server makes it private, and only its members can do that.',
      ),
      false when _publicHost && public && _done.isEmpty => raftFormat(
        context,
        '{channel} will become private once connected.',
        {'channel': '#${widget.channel.name}'},
      ),
      _ => _description(context),
    };
    final sheet = RaftFormFrame.sheetOf(context);
    return RaftDialog.card(
      key: const ValueKey('member-connect-dialog'),
      title: raftText(context, 'Connect your servers'),
      description: description,
      onClose: () => Navigator.of(context).maybePop(),
      closeEnabled: !_busy,
      pinFooterAtLargeText: true,
      footer: Wrap(
        spacing: RaftSpace.x2,
        children: [
          RaftButton(
            label: raftText(
              context,
              _done.isNotEmpty
                  ? 'Close'
                  : widget.backToEmails
                  ? 'Back'
                  : 'Cancel',
            ),
            tone: RaftButtonRecipeVariant.ghost,
            onPressed: _busy ? null : () => Navigator.of(context).pop(),
          ),
          if (!locked && !empty)
            RaftButton(
              label: _busy
                  ? raftText(context, 'Connecting…')
                  : selection.length < 2
                  ? raftText(context, 'Connect')
                  : raftFormat(context, 'Connect {count} servers', {
                      'count': selection.length,
                    }),
              tone: RaftButtonRecipeVariant.accent,
              onPressed:
                  _canConnect && !_busy && !_closed && selection.isNotEmpty
                  ? _submit
                  : null,
            ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (sheet && (widget.guestEntry || _publicHost || _cardEntry))
            RaftAuthNote(description),
          if (widget.guestEntry) RaftAuthNote(_description(context)),
          for (final line in _lines) RaftErrorBanner(line),
          if (empty)
            RaftAuthNote(
              raftFormat(
                context,
                "You don't have a server that can connect to {channel}. Servers you own or administer appear here.",
                {'channel': '#${widget.channel.name}'},
              ),
            ),
          for (final row in rows) ...[
            RaftCheckboxRow(
              title: row.server.name,
              description: raftText(
                context,
                _done.contains(row.server.id)
                    ? 'Connected just now'
                    : row.connected
                    ? 'Already connected'
                    : !row.eligible
                    ? 'Only an owner or admin can connect it'
                    : _limits[row.server.id]?['atLimit'] == true
                    ? 'Free · in another external channel'
                    : row.server.json['role'] == 'owner'
                    ? "You're the owner"
                    : "You're an admin",
              ),
              value: selection.contains(row.server.id),
              onChanged: !_canConnect || _busy || _closed || !_selectable(row)
                  ? null
                  : (value) => setState(() {
                      if (value) {
                        _selected.add(row.server.id);
                      } else {
                        _selected.remove(row.server.id);
                      }
                    }),
            ),
            if (!locked && _limits[row.server.id]?['atLimit'] == true)
              _limits[row.server.id]?['canUpgrade'] == true &&
                      row.server.string('role') == 'owner'
                  ? externalInviteButton(
                      raftFormat(context, 'Upgrade {server}', {
                        'server': row.server.name,
                      }),
                      () => upgradeExternalServerOrToast(
                        context,
                        (id) => openWebBilling(
                          coordinator: widget.workspace.client.origin,
                          slug: row.server.string('slug'),
                          gate: WebBillingGate.externalChannelFreeLimit,
                        ),
                        row.server.id,
                      ),
                    )
                  : RaftAuthNote(
                      raftFormat(
                        context,
                        'Ask an owner of {server} to upgrade',
                        {'server': row.server.name},
                      ),
                    ),
          ],
          if (widget.guestEntry)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: RaftButton(
                key: const ValueKey('member-connect-create-server'),
                label: raftText(context, 'Create a server and connect'),
                tone: RaftButtonRecipeVariant.ghost,
                onPressed: _busy || _closed || !_canConnect
                    ? null
                    : () => setState(() => _creating = true),
              ),
            ),
          if (widget.guestEntry && selection.isNotEmpty)
            RaftAuthNote(
              raftFormat(
                context,
                "You'll be in {channel} through {server}, not as a guest. If {server} is disconnected later and it's your only way in, you leave the channel.",
                {
                  'channel': '#${widget.channel.name}',
                  'server': _name(selection.first),
                },
              ),
            ),
          if (!locked && (widget.channel.type == 'private' || _publicHost))
            RaftAuthNote(
              raftFormat(
                context,
                '{channel} becomes a channel shared with other servers, and the servers you connect see its earlier messages.',
                {'channel': '#${widget.channel.name}'},
              ),
            ),
        ],
      ),
    );
  }
}
