import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/cause_notice.dart';
import '../data/external_invite_api.dart';
import '../data/user_error.dart';

final _slugCharacter = RegExp('[^a-z0-9-]');
final _nameSlugSeparator = RegExp('[^a-z0-9]+');
final _slugEdges = RegExp(r'^-+|-+$');
final _validSlug = RegExp(r'^[a-z][a-z0-9-]*$');

class ChannelMemberConnectNewServer extends StatefulWidget {
  const ChannelMemberConnectNewServer({
    super.key,
    required this.channel,
    required this.hostName,
    required this.canCreate,
    required this.onCreate,
    required this.onKeptServer,
    required this.onBack,
    required this.onConnected,
  });

  final RaftChannel channel;
  final String hostName;
  final bool Function() canCreate;
  final Future<ExternalJson> Function(String name, String slug) onCreate;
  final VoidCallback onKeptServer, onBack;
  final ValueChanged<ExternalJson> onConnected;

  @override
  State<ChannelMemberConnectNewServer> createState() =>
      _ChannelMemberConnectNewServerState();
}

class _ChannelMemberConnectNewServerState
    extends State<ChannelMemberConnectNewServer> {
  final _name = TextEditingController();
  final _slug = TextEditingController();
  final _nameIssue = CauseNotice(),
      _slugIssue = CauseNotice(),
      _failure = CauseNotice();
  bool _slugTouched = false, _busy = false;
  String? _createdName;

  @override
  void dispose() {
    _name.dispose();
    _slug.dispose();
    super.dispose();
  }

  String _toSlug(String value) =>
      value.toLowerCase().replaceAll(_slugCharacter, '-');

  Future<void> _submit() async {
    if (_busy || _createdName != null || !widget.canCreate()) return;
    final name = _name.text.trim();
    final slug = _slug.text;
    setState(() {
      _failure.clear();
      _nameIssue.raise(name.isEmpty ? 'Enter a name for the server.' : null);
      _slugIssue.raise(switch (slug) {
        '' => 'Enter a slug.',
        _ when slug.length < 5 => 'Use at least {count} characters.',
        _ when !_validSlug.hasMatch(slug) => 'Start with a letter, and use only lowercase letters, numbers and hyphens.',
        _ => null,
      });
      _busy = !_nameIssue.isActive && !_slugIssue.isActive;
    });
    if (!_busy) return;

    try {
      final result = await widget.onCreate(name, slug);
      if (!mounted) return;
      final id = externalString(result['serverId']);
      final outcomes = externalRows(result['servers']);
      final outcome = outcomes
          .where((row) => row['serverId'] == id)
          .firstOrNull;
      if (id.isNotEmpty &&
          (outcome?['state'] == 'connected' ||
              outcome?['state'] == 'connecting')) {
        widget.onConnected({
          ...result,
          'createdServer': {'id': id, 'name': name},
        });
        return;
      }
      final status = outcome?['status'];
      final failure = outcome == null
          ? null
          : RaftApiException.response(
              externalString(outcome['error']),
              status: status is int ? status : null,
              body: outcome,
            );
      _showFailure(name, failure, kept: id.isNotEmpty);
    } catch (error) {
      if (!mounted) return;
      final kept =
          error is RaftApiException && error.details['serverId'] is String;
      if (!kept &&
          error is RaftApiException &&
          const {'server_slug_taken', 'slug_taken'}.contains(error.code)) {
        setState(
          () => _slugIssue.raise('This slug is taken. Try another one.'),
        );
      } else {
        _showFailure(name, error, kept: kept);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showFailure(String name, Object? error, {required bool kept}) {
    setState(() {
      if (kept) _createdName = name;
      _failure.raise(
        userErrorText(error, fallback: 'Something went wrong. Try again.'),
      );
    });
    if (kept) widget.onKeptServer();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = !_busy && _createdName == null && widget.canCreate();
    final description = raftFormat(
      context,
      "You'll own the new server, and it will connect to {channel} in {server}.",
      {'channel': '#${widget.channel.name}', 'server': widget.hostName},
    );
    return PopScope(
      canPop: !_busy,
      child: RaftDialog.card(
        key: const ValueKey('member-connect-new-server'),
        title: raftText(context, 'Create a new server'),
        description: description,
        onClose: () => Navigator.of(context).maybePop(),
        closeEnabled: !_busy,
        actions: Wrap(
          spacing: RaftSpace.x2,
          children: [
            RaftButton(
              label: raftText(context, 'Back'),
              tone: RaftButtonRecipeVariant.ghost,
              onPressed: _busy ? null : widget.onBack,
            ),
            RaftButton(
              label: raftText(context, _busy ? 'Creating…' : 'Create'),
              tone: RaftButtonRecipeVariant.accent,
              onPressed: enabled ? _submit : null,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: RaftSpace.x2,
          children: [
            if (RaftFormFrame.sheetOf(context)) RaftAuthNote(description),
            if (_createdName case final name?)
              RaftAuthNote(
                raftFormat(context, 'Your new server {target} was created.', {
                  'target': name,
                }),
              ),
            if (_failure.message case final error?) RaftErrorBanner(error),
            RaftAuthField(
              label: raftText(context, 'Server name'),
              error: _nameIssue.message == null
                  ? null
                  : raftText(context, _nameIssue.message!),
              child: RaftTextInput(
                controller: _name,
                enabled: enabled,
                semanticLabel: raftText(context, 'Server name'),
                onChanged: (value) => setState(() {
                  _nameIssue.clear();
                  if (!_slugTouched) {
                    _slug.text = value
                        .toLowerCase()
                        .replaceAll(_nameSlugSeparator, '-')
                        .replaceAll(_slugEdges, '');
                  }
                }),
              ),
            ),
            RaftAuthField(
              label: raftText(context, 'Server URL'),
              error: _slugIssue.message == null
                  ? null
                  : raftFormat(context, _slugIssue.message!, {'count': 5}),
              child: RaftSlugInput(
                controller: _slug,
                enabled: enabled,
                semanticLabel: raftText(context, 'Server URL'),
                onChanged: (value) => setState(() {
                  _slugTouched = true;
                  _slugIssue.clear();
                  final slug = _toSlug(value);
                  if (value != slug) {
                    _slug.value = TextEditingValue(
                      text: slug,
                      selection: TextSelection.collapsed(offset: slug.length),
                    );
                  }
                }),
                onSubmitted: (_) => _submit(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
