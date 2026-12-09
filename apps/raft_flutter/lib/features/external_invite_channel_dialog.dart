import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/external_invite_api.dart';
import '../data/external_invite_review.dart';
import '../data/user_error.dart';
import '../data/workspace_controller.dart';
import 'channel_joint_section_actions.dart'
    show
        jointConnectRows,
        publicHostConnectRows,
        showActionServerConnectDialog,
        showPublicHostConnectDialog;
import 'external_invite_page_frame.dart';
import 'icu_message.dart';
import 'management_support.dart' show pageIdentity;
import 'workspace_web_billing.dart';

Future<ExternalJson?> showExternalInviteDialog(
  BuildContext context,
  WorkspaceController workspace,
  RaftChannel channel, {
  List<String> initialEmails = const [],
  Future<void> Function(Route<dynamic>?)? onConnected,
  bool Function()? canAct,
  bool Function(Route<dynamic>?)? canRetry,
  ValueChanged<Route<dynamic>?>? onRoute,
  ValueListenable<int?>? channelSlots,
}) => showRaftForm<ExternalJson>(
  context,
  dismissible: false,
  dragDismissible: false,
  guardUnsaved: false,
  builder: (context) {
    onRoute?.call(ModalRoute.of(context));
    return ExternalInviteForm._(
      workspace,
      channel,
      initialEmails,
      canAct,
      canRetry,
      onConnected,
      onRoute,
      channelSlots,
    );
  },
);

String externalChannelFailure(BuildContext context, Object error) {
  if (error is RaftUserError) return raftText(context, userErrorText(error));
  return raftRefusalSentence(error) ??
      raftText(
        context,
        externalErrorStatus(error) == 429
            ? 'Too many attempts. Wait a minute and try again.'
            : 'Something went wrong. Try again.',
      );
}

class ExternalInviteForm extends StatefulWidget {
  const ExternalInviteForm._(
    this.workspace,
    this.channel,
    this.initialEmails,
    this.canAct,
    this.canRetry,
    this.onConnected,
    this.onRoute,
    this.channelSlots,
  ) : createChannel = null,
      onCreateFailure = null,
      channelName = null,
      members = null,
      details = null,
      onBackToDetails = null,
      onCompleted = null,
      onBusyChanged = null;

  const ExternalInviteForm.forCreate({
    super.key,
    required this.workspace,
    required this.createChannel,
    required this.onCreateFailure,
    required this.channelName,
    required this.members,
    required this.details,
    required this.onBackToDetails,
    required this.onCompleted,
    required this.onBusyChanged,
  }) : channel = null,
       initialEmails = const [],
       canAct = null,
       canRetry = null,
       onConnected = null,
       onRoute = null,
       channelSlots = null;

  final WorkspaceController workspace;
  final RaftChannel? channel;
  final List<String> initialEmails;
  final bool Function()? canAct;
  final bool Function(Route<dynamic>?)? canRetry;
  final Future<void> Function(Route<dynamic>?)? onConnected;
  final ValueChanged<Route<dynamic>?>? onRoute;
  final ValueListenable<int?>? channelSlots;
  final Future<RaftChannel> Function()? createChannel;
  final String? Function(Object)? onCreateFailure;
  final String? channelName;
  final Widget? members, details;
  final VoidCallback? onBackToDetails;
  final ValueChanged<ExternalJson>? onCompleted;
  final ValueChanged<bool>? onBusyChanged;

  @override
  State<ExternalInviteForm> createState() => _ExternalInviteFormState();
}

class _ExternalInviteFormState extends State<ExternalInviteForm> {
  late final _api = ExternalInviteApi(widget.workspace.command);
  late final _serverName = widget.workspace.server?.name ?? '';
  late final String _scope;
  late final _makePrivate = widget.channel?.type == 'channel';
  late RaftChannel? _channel = widget.channel;
  late final _emails = TextEditingController(
    text: widget.initialEmails.join(', '),
  );
  final _selectedServers = <String>{};
  List<ExternalJson> _servers = const [];
  bool _busy = false;
  ExternalInviteReview? _preview;
  final _serverSearch = TextEditingController();
  final _connectFocus = FocusNode();
  bool _connectOpen = false;
  RaftUnsavedGuardState? _guard;
  Object? _error;

  List<String> get _entries => _emails.text
      .trim()
      .split(RegExp(r'[,;\s]+'))
      .where((e) => e.isNotEmpty)
      .toList();

  @override
  void initState() {
    super.initState();
    _scope = pageIdentity(widget.workspace);
    widget.channelSlots?.addListener(_slotsChanged);
    _guard = RaftUnsavedGuard.maybeOf(context)?..watch(_draftChanged);
    unawaited(_readServers());
  }

  @override
  void dispose() {
    widget.channelSlots?.removeListener(_slotsChanged);
    _guard?.unwatch(_draftChanged);
    _emails.dispose();
    _serverSearch.dispose();
    _connectFocus.dispose();
    super.dispose();
  }

  void _slotsChanged() => setState(() {});

  bool _draftChanged() =>
      !_busy &&
      _channel == null &&
      (_emails.text.isNotEmpty || _selectedServers.isNotEmpty);

  Future<void> _readServers() async {
    try {
      final rows = await _api.ownServers();
      final connected = externalRows(_channel?.json['jointServers'])
          .where((row) => row['status'] == 'active')
          .map((row) => row['serverId'])
          .toSet();
      if (mounted) {
        setState(
          () => _servers = rows
              .where((row) => !connected.contains(row['id']))
              .toList(),
        );
      }
    } on RaftApiException {
      // The dialog can still send email when the optional list is unavailable.
    }
  }

  Future<void> _perform(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    widget.onBusyChanged?.call(true);
    _guard?.recheck();
    try {
      _checkScope();
      await action();
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        widget.onBusyChanged?.call(false);
        _guard?.recheck();
      }
    }
  }

  void _checkScope() {
    if (_scope != pageIdentity(widget.workspace) ||
        widget.canAct?.call() == false) {
      throw const RaftUserError('Server access changed. Reopen this form.');
    }
  }

  Future<void> _review() async {
    final entries = _entries;
    if (entries.length > 20 || entries.isEmpty && _selectedServers.isEmpty) {
      return;
    }
    await _perform(() async {
      final preview = entries.isEmpty
          ? <String, dynamic>{}
          : await _api.previewEmails(_channel?.id, entries);
      if (!mounted) return;
      _checkScope();
      setState(
        () => _preview = ExternalInviteReview(
          preview,
          widget.workspace.client.user?.string('email'),
        ),
      );
    });
  }

  Future<void> _send() => _perform(() async {
    final preview = _preview!;
    final addresses = preview.recipients;
    if (_channel == null) {
      try {
        _channel = await widget.createChannel!();
      } catch (failure) {
        if (mounted) {
          final message = widget.onCreateFailure!(failure);
          setState(() {
            _preview = null;
            _error = message == null ? null : RaftUserError(message);
          });
        }
        return;
      }
      if (!mounted) return;
      _checkScope();
    }
    final channelId = _channel!.id;
    final result = addresses.isEmpty
        ? <String, dynamic>{}
        : await _api.sendEmails(
            channelId,
            addresses,
            makePrivate: _makePrivate,
            connectInviteMemberEmails: preview.memberEmails,
          );
    _checkScope();
    if (_selectedServers.isNotEmpty) {
      try {
        final connected = await _api.connectOwn(
          channelId,
          _selectedServers.toList(),
          makePrivate: _makePrivate,
        );
        result['servers'] = connected['servers'];
        result['serverNames'] = {
          for (final row in _servers)
            if (_selectedServers.contains(row['id']))
              externalString(row['id']): externalString(row['name']),
        };
        if (externalConnectionSucceeded(connected)) {
          unawaited(widget.onConnected?.call(null));
        }
      } catch (_) {
        result['serversFailed'] = true;
      }
    }
    if (!mounted) return;
    if (widget.createChannel != null) {
      _checkScope();
      final sentInvite = externalRows(result['sent']).isNotEmpty;
      final connectedServer = externalRows(result['servers']).any(
        (server) => switch (server['state']) {
          'connected' || 'connecting' => true,
          _ => false,
        },
      );
      if (sentInvite || connectedServer) {
        await widget.workspace.refreshChannel(channelId);
        if (!mounted) return;
        _checkScope();
      }
    }
    _checkScope();
    _complete(result);
  });

  void _complete(ExternalJson result) {
    final onCompleted = widget.onCompleted;
    if (onCompleted == null) {
      Navigator.of(context).pop(result);
    } else {
      onCompleted(result);
    }
  }

  Future<void> _openConnect() async {
    if (_connectOpen || _busy || pageIdentity(widget.workspace) != _scope) {
      return;
    }
    final channel = widget.channel;
    if (channel == null) return;
    if (widget.canAct?.call() == false) return;
    _connectOpen = true;
    try {
      final result = _makePrivate
          ? await showPublicHostConnectDialog(
              context,
              widget.workspace,
              channel,
              _servers,
              onConnected: widget.onConnected,
              canAct: widget.canAct,
              canRetry: widget.canRetry,
              onRoute: widget.onRoute,
            )
          : await showActionServerConnectDialog(
              context,
              widget.workspace,
              channel,
              onConnected: widget.onConnected,
              canAct: widget.canAct,
              canRetry: widget.canRetry,
              onRoute: widget.onRoute,
              backToEmails: true,
            );
      if (!mounted || pageIdentity(widget.workspace) != _scope) return;
      if (result != null) {
        _complete(result);
      } else if (widget.canAct?.call() == false) {
        if (ModalRoute.of(context)?.isCurrent == true) {
          Navigator.of(context).pop();
        }
      } else {
        _connectFocus.requestFocus();
      }
    } finally {
      _connectOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final details = widget.details;
    if (details != null) return details;
    String tr(String copy) => raftText(context, copy);
    String fmt(String copy, Map<String, Object> values) =>
        raftFormat(context, copy, values);
    final preview = _preview;
    final review = preview != null;
    final count = _entries.length;
    final inviteCount = preview?.outsiderEmails.length ?? 0;
    final recipients = preview?.recipients ?? const <String>[];
    final notSent = preview?.notSent ?? const [];
    final taking = inviteCount + _selectedServers.length;
    final slots = preview?.slotsLeft;
    final typedSlots = count == 0 || _scope != pageIdentity(widget.workspace)
        ? null
        : widget.channelSlots?.value;
    final joint = _channel?.type == 'joint';
    final typedHint = _slotsHint(
      context,
      typedSlots != null && typedSlots <= 20 ? typedSlots : null,
      count + _selectedServers.length,
      joint: joint,
    );
    final reviewHint = _slotsHint(context, slots, taking, joint: joint);
    final overSlots = slots != null && taking > slots;
    final hasActions = recipients.isNotEmpty || _selectedServers.isNotEmpty;
    final enabled =
        !_busy &&
        (review
            ? !overSlots && hasActions
            : count <= 20 && (count > 0 || _selectedServers.isNotEmpty));
    final error = _error;
    final newChannelFlow = widget.createChannel != null;
    final creating = newChannelFlow && _channel == null;
    final channel = widget.channel;
    final useConnectionDialog = _makePrivate || widget.canAct != null;
    final connectLink =
        useConnectionDialog &&
        !review &&
        channel != null &&
        (_makePrivate
            ? publicHostConnectRows(
                widget.workspace,
                channel,
                _servers,
              ).isNotEmpty
            : jointConnectRows(
                widget.workspace,
                channel,
              ).any((row) => row.eligible));
    final card = RaftDialog.card(
      key: ValueKey(
        !newChannelFlow
            ? 'add-external-member-dialog'
            : 'create-external-channel-invites',
      ),
      title: !review && widget.channelName != null
          ? fmt('Add people to #{name}', {'name': widget.channelName!})
          : fmt('Invite people outside {server}', {'server': _serverName}),
      onClose: () {
        if (!_busy) Navigator.of(context).maybePop();
      },
      closeEnabled: !_busy,
      actions: Wrap(
        alignment: WrapAlignment.end,
        spacing: RaftSpace.x2,
        runSpacing: RaftSpace.x2,
        children: [
          if (connectLink)
            RaftButton(
              key: const ValueKey('external-invite-connect-servers'),
              label: tr('Connect your servers'),
              focusNode: _connectFocus,
              tone: RaftButtonRecipeVariant.ghost,
              onPressed: _busy ? null : _openConnect,
            ),
          RaftButton(
            label: tr(review || creating ? 'Back' : 'Cancel'),
            onPressed: _busy
                ? null
                : () {
                    if (review) {
                      setState(() {
                        _preview = null;
                        _error = null;
                      });
                    } else if (creating) {
                      setState(() => _error = null);
                      widget.onBackToDetails!();
                    } else if (newChannelFlow) {
                      _complete({});
                    } else {
                      Navigator.of(context).pop();
                    }
                  },
            tone: RaftButtonRecipeVariant.ghost,
          ),
          if (newChannelFlow && !creating && review)
            RaftButton(
              label: tr('Skip'),
              onPressed: _busy ? null : () => _complete({}),
              tone: RaftButtonRecipeVariant.ghost,
            ),
          RaftButton(
            label: tr(
              review
                  ? (_busy
                        ? 'Sending…'
                        : creating
                        ? 'Create and invite'
                        : 'Invite')
                  : (_busy
                        ? 'Checking…'
                        : creating
                        ? 'Create and invite'
                        : 'Next'),
            ),
            tone: RaftButtonRecipeVariant.accent,
            onPressed: enabled ? (review ? _send : _review) : null,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_makePrivate && (!review || taking > 0))
            RaftAuthNote(
              tr(
                'Inviting people from outside makes this channel private. Only its members will see it.',
              ),
            ),
          if (newChannelFlow && !creating)
            RaftAuthNote(
              fmt(
                "#{name} was created, but the invites weren't sent. Try again, or skip and invite people later.",
                {'name': _channel!.name},
              ),
            ),
          if (!review) ...[
            RaftAuthField(
              label: tr('Invite by email'),
              helper: fmt(
                'Separate emails with commas, spaces or new lines. Up to {max}.',
                {'max': 20},
              ),
              error: count <= 20
                  ? null
                  : fmt('Up to {max} emails at a time. Remove {count}.', {
                      'max': 20,
                      'count': count - 20,
                    }),
              child: RaftTextarea(
                rows: 4,
                fieldKey: const ValueKey('external-invite-emails'),
                controller: _emails,
                hintText: tr("alex@example.com, sam@example.org, …"),
                enabled: !_busy,
                onChanged: (_) {
                  setState(() => _error = null);
                  _guard?.recheck();
                },
              ),
            ),
            if (typedHint != null)
              Semantics(liveRegion: true, child: RaftAuthNote(typedHint)),
            if (!useConnectionDialog && _servers.isNotEmpty) ...[
              RaftAuthNote(tr('Connect your servers')),
              RaftTextInput(
                hintText: tr('Search servers'),
                leadingGlyph: RaftGlyph.search,
                enabled: !_busy,
                controller: _serverSearch,
                onChanged: (_) => setState(() {}),
              ),
              for (final row in _servers)
                if (externalString(row['name'])
                    .toLowerCase()
                    .contains(_serverSearch.text.trim().toLowerCase()))
                  RaftCheckboxRow(
                    title: externalString(row['name']),
                    description: row['atLimit'] == true
                        ? tr('At external channel limit')
                        : null,
                    value: _selectedServers.contains(row['id']),
                    onChanged: row['atLimit'] == true || _busy
                        ? null
                        : (selected) => setState(() {
                            final id = row['id'] as String;
                            if (selected) {
                              _selectedServers.add(id);
                            } else {
                              _selectedServers.remove(id);
                            }
                            _guard?.recheck();
                          }),
                  ),
            ],
            if (creating && widget.members != null)
              IgnorePointer(ignoring: _busy, child: widget.members),
          ] else ...[
            if (recipients.isNotEmpty || notSent.isNotEmpty)
              RaftAuthNote(
                fmt(
                  'The invite link works for {days} days. People can join as a guest, or connect their server to bring in their agents and teammates.',
                  {'days': 14},
                ),
              ),
            if (recipients.isNotEmpty) ...[
              Semantics(
                header: true,
                child: RaftAuthNote(tr('Invited by email')),
              ),
              for (final email in recipients) _ExternalReviewRow(email),
            ],
            if (notSent.isNotEmpty) ...[
              Semantics(header: true, child: RaftAuthNote(tr('Not sent'))),
              for (final row in notSent)
                _ExternalReviewRow(row.email, tr(row.reason)),
            ],
            for (final row in _servers)
              if (_selectedServers.contains(row['id']))
                RaftAuthNote(
                  fmt('{server} connects now · no invite needed', {
                    'server': externalString(row['name']),
                  }),
                ),
            if (reviewHint != null)
              if (overSlots || slots == 0)
                RaftErrorBanner(reviewHint)
              else
                RaftAuthNote(reviewHint),
            if (!hasActions)
              RaftAuthNote(
                tr('No one on this list can be invited. Go back to change it.'),
              ),
          ],
          if (error != null) ...[
            RaftErrorBanner(externalChannelFailure(context, error)),
            if (externalErrorCode(error) == 'free_external_limit')
              RaftButton(
                label: tr('Upgrade'),
                onPressed: () => openWebBillingOrToast(
                  context,
                  widget.workspace,
                  gate: WebBillingGate.externalChannelFreeLimit,
                ),
              ),
          ],
        ],
      ),
    );
    return PopScope(
      canPop: !_busy,
      child: newChannelFlow ? RaftUnsavedGuardIgnore(child: card) : card,
    );
  }
}

String? _slotsHint(
  BuildContext context,
  int? slots,
  int taking, {
  bool joint = false,
}) {
  if (slots == null) return null;
  if (slots == 0) {
    return raftText(
      context,
      joint
          ? 'This channel is full. Withdraw an open invite, remove a guest or disconnect a server to make room.'
          : 'This channel is full. Withdraw an open invite or remove a guest to make room.',
    );
  }
  if (taking > slots) {
    return icuText(
      context,
      'This channel has {room, plural, one {# slot} other {# slots}} left. Remove {count} to continue.',
      {'room': slots, 'count': taking - slots},
    );
  }
  if (taking == 0 || slots > 20) return null;
  return taking == slots
      ? raftText(context, 'This fills the channel.')
      : raftFormat(context, 'You can invite {count} more.', {
          'count': slots - taking,
        });
}

class _ExternalReviewRow extends StatelessWidget {
  const _ExternalReviewRow(this.address, [this.status]);

  final String address;
  final String? status;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: RaftSpace.x1),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(address),
        if (status case final copy?) RaftAuthNote(copy),
      ],
    ),
  );
}
