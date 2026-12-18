import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import 'settings_anchor.dart';

RaftComposerSendKey accountComposerSendKey(RaftClient? client) =>
    RaftUserFields(client?.user?.json ?? const {}).composerSendKey ==
        'mod_enter'
    ? RaftComposerSendKey.modifiedEnter
    : RaftComposerSendKey.enter;

class ComposerSendKeySetting extends StatefulWidget {
  const ComposerSendKeySetting({super.key, required this.client});

  final RaftClient client;

  @override
  State<ComposerSendKeySetting> createState() => _ComposerSendKeySettingState();
}

class _ComposerSendKeySettingState extends State<ComposerSendKeySetting> {
  RaftComposerSendKey? saving;
  bool failed = false;
  int _ticket = 0;
  String? _userId;
  int _generation = -1;
  void Function()? _stopListening;

  void _bindClient() {
    _stopListening?.call();
    _stopListening = widget.client.whenWorkspaceEnds(_endWorkspace);
  }

  void _endWorkspace() {
    _ticket++;
    _userId = null;
    _generation = -1;
    if (!mounted) {
      saving = null;
      failed = false;
      return;
    }
    if (saving != null || failed) {
      setState(() {
        saving = null;
        failed = false;
      });
    }
  }

  void _syncAuthority() {
    final userId = widget.client.user?.id;
    final gen = widget.client.generation;
    if (userId != _userId || gen != _generation) {
      _userId = userId;
      _generation = gen;
      _ticket++;
      saving = null;
      failed = false;
    }
  }

  @override
  void initState() {
    super.initState();
    _syncAuthority();
    _bindClient();
  }

  @override
  void didUpdateWidget(covariant ComposerSendKeySetting oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.client, widget.client)) {
      _userId = null;
      _generation = -1;
      _bindClient();
    }
    _syncAuthority();
  }

  @override
  void dispose() {
    _stopListening?.call();
    _stopListening = null;
    super.dispose();
  }

  Future<void> change(RaftComposerSendKey next) async {
    _syncAuthority();
    final client = widget.client;
    final user = client.user;
    if (user == null ||
        saving != null ||
        next == accountComposerSendKey(client)) {
      return;
    }
    final generation = client.generation;
    final ticket = ++_ticket;
    final fields = {
      'composerSendKey': next == RaftComposerSendKey.enter
          ? 'enter'
          : 'mod_enter',
    };
    setState(() {
      saving = next;
      failed = false;
    });
    try {
      final response = await client.patch('/auth/me', data: fields);
      final current = client.user;
      if (ticket != _ticket ||
          !identical(client, widget.client) ||
          client.generation != generation ||
          current?.id != user.id) {
        return;
      }
      await client.replaceUser({
        ...current!.json,
        ...fields,
        if (response is Map<String, dynamic>) ...response,
      });
    } catch (_) {
      if (mounted &&
          ticket == _ticket &&
          identical(client, widget.client) &&
          client.generation == generation &&
          client.user?.id == user.id) {
        setState(() => failed = true);
      }
    } finally {
      if (mounted && ticket == _ticket) setState(() => saving = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final apple = switch (Theme.of(context).platform) {
      TargetPlatform.iOS || TargetPlatform.macOS => true,
      _ => false,
    };
    final sameScope =
        widget.client.user?.id == _userId &&
        widget.client.generation == _generation;
    final activeSaving = sameScope ? saving : null;
    final activeFailed = sameScope && failed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: RaftSpace.x6),
        const RaftSettingsSectionHeader(
          label: 'Keyboard',
          glyph: RaftGlyph.keyboard,
        ),
        RaftListRowGroup(
          children: [
            RaftSettingsAnchor(
              id: 'send-with',
              child: RaftListRow(
                variant: RaftListRowVariant.plain,
                interactive: false,
                children: [
                  Expanded(
                    child: LayoutBuilder(
                      builder: (_, box) {
                        final title = RaftListRowBody(
                          children: [
                            const RaftListRowTitle('Send messages with'),
                            if (activeFailed)
                              const RaftSaveStatus(
                                'Couldn’t change how messages send. Try again.',
                              ),
                          ],
                        );
                        final control =
                            RaftSegmentedControl<RaftComposerSendKey>(
                              label: 'Send messages with',
                              value:
                                  activeSaving ??
                                  accountComposerSendKey(widget.client),
                              onChanged: activeSaving == null ? change : null,
                              items: [
                                const RaftSegmentedOption(
                                  value: RaftComposerSendKey.enter,
                                  label: 'Enter',
                                ),
                                RaftSegmentedOption(
                                  value: RaftComposerSendKey.modifiedEnter,
                                  label: apple ? '⌘Enter' : 'Ctrl+Enter',
                                ),
                              ],
                            );
                        return box.maxWidth < 512
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: RaftSpace.x2,
                                children: [title, control],
                              )
                            : Row(
                                spacing: RaftSpace.x3,
                                children: [
                                  Expanded(child: title),
                                  control,
                                ],
                              );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
