// Web v1.71.2 Settings › IM bridges › Feishu, F6b (components/settings/
// FeishuBridgePairs.tsx; design "飞书 bridge MVP" 1.1 steps 4-5): pair a Raft
// channel with a group the bot is in (external groups are never listed), the
// pairs with their state, pause, resume and unpair, and the first enable of
// pairs waiting since pairing.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/feishu_bridge_provisioning.dart';
import '../data/feishu_bridge_setup.dart';
import 'icu_message.dart';

/// A Raft channel the person can pair (public or private, in this server).
typedef FeishuBridgeRaftChannel = ({String id, String name});

// "Waiting to enable" in the information tint: a muted badge would vanish on
// the row's own gray.
const Map<String, RaftBadgeRecipeVariant> _statusBadge = {
  'syncing': RaftBadgeRecipeVariant.success,
  'pending': RaftBadgeRecipeVariant.information,
  'paused': RaftBadgeRecipeVariant.warning,
  'stuck': RaftBadgeRecipeVariant.danger,
};

typedef _ChatsRead = ({String kind, List<FeishuBridgeChat> chats});

const _ChatsRead _idle = (kind: 'idle', chats: []);

class FeishuBridgePairs extends StatelessWidget {
  const FeishuBridgePairs({
    super.key,
    required this.api,
    required this.pairs,
    required this.managing,
    required this.busy,
    required this.outboundReady,
    required this.channels,
    required this.notes,
    required this.externalAt,
    required this.canAddPairs,
    required this.enableBlockedMinutes,
    required this.onPair,
    required this.onChangePair,
    required this.onEnable,
  });

  final FeishuBridgeProvisioningApi api;
  final List<FeishuBridgeChannelPair> pairs;
  final bool managing;
  final bool busy;

  /// Whether Raft can send to Feishu yet: a first enable waits for it.
  final bool outboundReady;
  final List<FeishuBridgeRaftChannel> channels;

  /// What the last change said about each pair (an enable's result, a
  /// refused resume), under its row.
  final Map<String, String> notes;

  /// Pairs an enable found in an external group, at the epoch it saw: not
  /// offered again while unchanged.
  final Map<String, int> externalAt;

  /// False while Feishu re-verifies the callback: existing pairs keep their
  /// controls; pairing and enabling wait.
  final bool canAddPairs;

  /// Minutes until preflight and enable may run again after their own 429;
  /// null when they may.
  final int? enableBlockedMinutes;
  final Future<bool> Function({
    required String raftChannelId,
    required String feishuChatId,
  })
  onPair;
  final Future<bool> Function(String change, FeishuBridgePairRef pair)
  onChangePair;
  final Future<bool> Function(List<FeishuBridgePairRef> pairs) onEnable;

  @override
  Widget build(BuildContext context) => managing
      ? _ManagedPairs(props: this)
      : _PairsView(props: this, chats: _idle);
}

/// An owner's or admin's view: the groups' names and the pairing form need a
/// read of Feishu's group list.
class _ManagedPairs extends StatefulWidget {
  const _ManagedPairs({required this.props});

  final FeishuBridgePairs props;

  @override
  State<_ManagedPairs> createState() => _ManagedPairsState();
}

class _ManagedPairsState extends State<_ManagedPairs> {
  _ChatsRead _chats = _idle;

  @override
  void initState() {
    super.initState();
    unawaited(_readChats());
  }

  Future<void> _readChats() async {
    if (mounted) setState(() => _chats = (kind: 'reading', chats: const []));
    try {
      final answer = await widget.props.api.listChats();
      if (mounted) setState(() => _chats = (kind: 'read', chats: answer.chats));
    } catch (_) {
      if (mounted) setState(() => _chats = (kind: 'failed', chats: const []));
    }
  }

  @override
  Widget build(BuildContext context) =>
      _PairsView(props: widget.props, chats: _chats, onRetryChats: _readChats);
}

class _PairsView extends StatelessWidget {
  const _PairsView({
    required this.props,
    required this.chats,
    this.onRetryChats,
  });

  final FeishuBridgePairs props;
  final _ChatsRead chats;
  final Future<void> Function()? onRetryChats;

  bool _foundExternal(FeishuBridgeChannelPair pair) =>
      props.externalAt[pair.bindingId] == pair.bindingEpoch;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final channelNames = {for (final c in props.channels) c.id: c.name};
    final chatNames = {
      if (chats.kind == 'read')
        for (final chat in chats.chats)
          if (chat.name != null) chat.chatId: chat.name!,
    };
    String channelOf(FeishuBridgeChannelPair pair) {
      final name = channelNames[pair.raftChannelId];
      return name == null
          ? raftText(context, 'Raft channel')
          : raftFormat(context, '#{name}', {'name': name});
    }

    String pairText(FeishuBridgeChannelPair pair) =>
        raftFormat(context, '{channel} ↔ {group}', {
          'channel': channelOf(pair),
          'group':
              chatNames[pair.feishuChatId] ?? raftText(context, 'Feishu group'),
        });

    final pending = [
      for (final pair in props.pairs)
        if (isFeishuBridgePairPending(pair) && !_foundExternal(pair)) pair,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RaftSpace.x3,
      children: [
        if (props.managing && !props.canAddPairs)
          Text(
            raftText(
              context,
              'You can pair more channels or enable sync once Feishu verifies the callback URL.',
            ),
            key: const ValueKey('feishu-bridge-pairing-waits'),
            style: t.scale(RaftTypeScale.caption, color: t.muted),
          ),
        if (props.managing && props.canAddPairs && onRetryChats != null)
          _PairForm(
            channels: props.channels,
            chats: chats,
            pairs: props.pairs,
            busy: props.busy,
            onRetryChats: onRetryChats!,
            onPair: props.onPair,
          ),
        if (props.pairs.isNotEmpty)
          Semantics(
            label: raftText(context, 'Paired channels'),
            child: Column(
              key: const ValueKey('feishu-bridge-pairs'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: RaftSpace.x2,
              children: [
                for (final pair in props.pairs)
                  _PairRow(
                    key: ValueKey('feishu-bridge-pair-${pair.bindingId}'),
                    pair: pair,
                    channel: channelOf(pair),
                    text: pairText(pair),
                    note:
                        props.notes[pair.bindingId] ??
                        (_foundExternal(pair)
                            ? feishuBridgePairResultLabels['external']
                            : null),
                    managing: props.managing,
                    busy: props.busy,
                    onChangePair: props.onChangePair,
                  ),
              ],
            ),
          ),
        if (props.managing && props.canAddPairs && pending.isNotEmpty)
          _EnableStep(
            pending: pending,
            labelOf: pairText,
            blockedMinutes: props.enableBlockedMinutes,
            outboundReady: props.outboundReady,
            busy: props.busy,
            onEnable: props.onEnable,
          ),
      ],
    );
  }
}

/// Step 4: a Raft channel and a group the bot is in; external groups are
/// never listed (design 1.1).
class _PairForm extends StatefulWidget {
  const _PairForm({
    required this.channels,
    required this.chats,
    required this.pairs,
    required this.busy,
    required this.onRetryChats,
    required this.onPair,
  });

  final List<FeishuBridgeRaftChannel> channels;
  final _ChatsRead chats;
  final List<FeishuBridgeChannelPair> pairs;
  final bool busy;
  final Future<void> Function() onRetryChats;
  final Future<bool> Function({
    required String raftChannelId,
    required String feishuChatId,
  })
  onPair;

  @override
  State<_PairForm> createState() => _PairFormState();
}

class _PairFormState extends State<_PairForm> {
  String? _channelId, _chatId;

  Future<void> _pair() async {
    final channel = _channelId, chat = _chatId;
    if (channel == null || chat == null) return;
    if (await widget.onPair(raftChannelId: channel, feishuChatId: chat) &&
        mounted) {
      setState(() {
        _channelId = null;
        _chatId = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final pairedChats = {for (final p in widget.pairs) p.feishuChatId};
    final chatItems = [
      if (widget.chats.kind == 'read')
        for (final chat in widget.chats.chats)
          if (!pairedChats.contains(chat.chatId))
            (value: chat.chatId, label: chat.name),
    ];
    final failed = widget.chats.kind == 'failed';
    return Column(
      key: const ValueKey('feishu-bridge-pair-form'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RaftSpace.x3,
      children: [
        const RaftSeparator(),
        Padding(
          padding: const EdgeInsets.only(top: RaftSpace.x4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: RaftSpace.x3,
            children: [
              Text(
                raftText(context, 'Pair channels'),
                style: t.scale(
                  RaftTypeScale.subhead,
                  weight: FontWeight.w600,
                  color: t.strong,
                ),
              ),
              RaftField(
                label: 'Raft channel',
                compact: true,
                child: RaftSelectField<String>(
                  key: const ValueKey('feishu-bridge-pair-channel'),
                  value: _channelId,
                  placeholder: raftText(context, 'Choose a channel'),
                  items: [
                    for (final channel in widget.channels)
                      RaftSelectItem(
                        value: channel.id,
                        label: raftFormat(context, '#{name}', {
                          'name': channel.name,
                        }),
                      ),
                  ],
                  onChanged: widget.busy
                      ? null
                      : (value) => setState(() => _channelId = value),
                ),
              ),
              RaftField(
                label: 'Feishu group',
                compact: true,
                hint: raftText(
                  context,
                  "External groups can't sync, so they aren't listed.",
                ),
                child: RaftSelectField<String>(
                  key: const ValueKey('feishu-bridge-pair-chat'),
                  value: _chatId,
                  placeholder: raftText(
                    context,
                    widget.chats.kind == 'reading'
                        ? 'Reading groups from Feishu…'
                        : 'Choose a group',
                  ),
                  items: [
                    for (final chat in chatItems)
                      RaftSelectItem(
                        value: chat.value,
                        label: chat.label ?? raftText(context, 'Unnamed group'),
                      ),
                  ],
                  onChanged: widget.busy
                      ? null
                      : (value) => setState(() => _chatId = value),
                ),
              ),
              if (widget.chats.kind == 'read' && chatItems.isEmpty)
                Text(
                  raftText(
                    context,
                    'No groups to pair. Add the bot to a group in Feishu first.',
                  ),
                  key: const ValueKey('feishu-bridge-no-groups'),
                  style: t.scale(RaftTypeScale.caption, color: t.muted),
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: RaftButton(
                  key: const ValueKey('feishu-bridge-pair-submit'),
                  label: raftText(context, 'Pair'),
                  uiVariant: RaftButtonVariant.outline,
                  uiSize: RaftButtonSize.md,
                  onPressed:
                      widget.busy || _channelId == null || _chatId == null
                      ? null
                      : () => unawaited(_pair()),
                ),
              ),
              if (failed)
                Wrap(
                  key: const ValueKey('feishu-bridge-groups-failed'),
                  spacing: RaftSpace.x2,
                  runSpacing: RaftSpace.x1,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      raftText(
                        context,
                        "Couldn't read your Feishu groups. Try again.",
                      ),
                      style: t.scale(RaftTypeScale.caption, color: t.muted),
                    ),
                    RaftButton(
                      key: const ValueKey('feishu-bridge-groups-retry'),
                      label: raftText(context, 'Try again'),
                      uiVariant: RaftButtonVariant.outline,
                      uiSize: RaftButtonSize.sm,
                      onPressed: () => unawaited(widget.onRetryChats()),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PairRow extends StatefulWidget {
  const _PairRow({
    super.key,
    required this.pair,
    required this.channel,
    required this.text,
    required this.note,
    required this.managing,
    required this.busy,
    required this.onChangePair,
  });

  final FeishuBridgeChannelPair pair;
  final String channel, text;
  final String? note;
  final bool managing, busy;
  final Future<bool> Function(String change, FeishuBridgePairRef pair)
  onChangePair;

  @override
  State<_PairRow> createState() => _PairRowState();
}

class _PairRowState extends State<_PairRow> {
  /// The epoch the Unpair confirmation was opened at: a change closes it.
  int? _unpairAt;

  Future<void> _askUnpair() async {
    final at = widget.pair.bindingEpoch;
    setState(() => _unpairAt = at);
    final confirmed = await showRaftDialog<bool>(
      context: context,
      builder: (_) => RaftConfirmDialog(
        title: raftFormat(context, 'Unpair {channel}?', {
          'channel': widget.channel,
        }),
        message: raftText(
          context,
          'Messages stop syncing between this channel and its Feishu group. Messages already synced stay in the channel.',
        ),
        confirmLabel: raftText(context, 'Unpair'),
        confirmVariant: RaftButtonRecipeVariant.danger,
        confirmKey: const ValueKey('feishu-bridge-unpair-confirm'),
        onConfirm: () async {},
      ),
    );
    if (confirmed == true && mounted) {
      await widget.onChangePair('unpair', (
        bindingId: widget.pair.bindingId,
        bindingEpoch: at,
      ));
    }
    if (mounted) setState(() => _unpairAt = null);
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final pair = widget.pair;
    final status = feishuBridgePairStatus(pair);
    final reason = feishuBridgePairReason(pair, managing: widget.managing);
    final ref = (bindingId: pair.bindingId, bindingEpoch: pair.bindingEpoch);
    final unpairChanged = _unpairAt != null && _unpairAt != pair.bindingEpoch;
    return RaftCard(
      padding: const EdgeInsets.symmetric(
        horizontal: RaftSpace.x3,
        vertical: RaftSpace.x2,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: RaftSpace.x1,
              children: [
                Text(
                  widget.text,
                  style: t.scale(
                    RaftTypeScale.callout,
                    weight: FontWeight.w600,
                    color: t.strong,
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: RaftBadge(
                    label: raftText(
                      context,
                      feishuBridgePairStatusLabels[status] ?? status,
                    ),
                    variant:
                        _statusBadge[status] ?? RaftBadgeRecipeVariant.muted,
                  ),
                ),
                if (reason != null)
                  Text(
                    raftText(context, reason),
                    key: const ValueKey('feishu-bridge-pair-reason'),
                    style: t.scale(RaftTypeScale.footnote, color: t.strong),
                  ),
                if (widget.note != null)
                  Text(
                    raftText(context, widget.note!),
                    key: const ValueKey('feishu-bridge-pair-result'),
                    style: t.scale(
                      RaftTypeScale.caption,
                      color: t.colors['warning-strong'] ?? t.strong,
                    ),
                  ),
                if (unpairChanged)
                  Text(
                    raftText(
                      context,
                      'This pair just changed. Check it before you unpair.',
                    ),
                    key: const ValueKey('feishu-bridge-unpair-changed'),
                    style: t.scale(
                      RaftTypeScale.caption,
                      color: t.colors['warning-strong'] ?? t.strong,
                    ),
                  ),
              ],
            ),
          ),
          if (widget.managing) ...[
            const SizedBox(width: RaftSpace.x3),
            Wrap(
              spacing: RaftSpace.x1,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (status == 'syncing')
                  RaftButton(
                    key: const ValueKey('feishu-bridge-pair-pause'),
                    label: raftText(context, 'Pause'),
                    uiVariant: RaftButtonVariant.outline,
                    uiSize: RaftButtonSize.sm,
                    onPressed: widget.busy
                        ? null
                        : () => unawaited(widget.onChangePair('pause', ref)),
                  ),
                if (feishuBridgePairResumable(pair))
                  RaftButton(
                    key: const ValueKey('feishu-bridge-pair-resume'),
                    label: raftText(context, 'Resume'),
                    uiVariant: RaftButtonVariant.outline,
                    uiSize: RaftButtonSize.sm,
                    onPressed: widget.busy
                        ? null
                        : () => unawaited(widget.onChangePair('resume', ref)),
                  ),
                RaftButton(
                  key: const ValueKey('feishu-bridge-pair-unpair'),
                  label: raftText(context, 'Unpair'),
                  uiVariant: RaftButtonVariant.ghost,
                  uiSize: RaftButtonSize.sm,
                  onPressed: widget.busy ? null : () => unawaited(_askUnpair()),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Step 5: the pairs waiting for their first enable, chosen one by one,
/// enabled through a confirmation that says held messages come too and takes
/// the person's statement that Feishu approved im:message.group_msg. Waits
/// for Raft to be able to send to Feishu.
class _EnableStep extends StatefulWidget {
  const _EnableStep({
    required this.pending,
    required this.labelOf,
    required this.blockedMinutes,
    required this.outboundReady,
    required this.busy,
    required this.onEnable,
  });

  final List<FeishuBridgeChannelPair> pending;
  final String Function(FeishuBridgeChannelPair pair) labelOf;
  final int? blockedMinutes;
  final bool outboundReady, busy;
  final Future<bool> Function(List<FeishuBridgePairRef> pairs) onEnable;

  @override
  State<_EnableStep> createState() => _EnableStepState();
}

class _EnableStepState extends State<_EnableStep> {
  final Set<String> _skipped = {};

  List<FeishuBridgePairRef> get _chosen => [
    for (final pair in widget.pending)
      if (!_skipped.contains(pair.bindingId))
        (bindingId: pair.bindingId, bindingEpoch: pair.bindingEpoch),
  ].take(feishuBridgePairCheckLimit).toList();

  Future<void> _open() async {
    final target = _chosen;
    if (target.isEmpty) return;
    final approved = ValueNotifier<bool>(false);
    try {
      final count = target.length;
      final confirmed = await showRaftDialog<bool>(
        context: context,
        builder: (_) => RaftConfirmDialog(
          title: icuText(
            context,
            'Enable {count, plural, one {# pair} other {# pairs}}?',
            {'count': count},
          ),
          message: raftText(
            context,
            'Messages will sync both ways between the Feishu groups and the Raft channels. Feishu messages held since pairing, up to 30 days, will also be added.',
          ),
          content: ValueListenableBuilder<bool>(
            valueListenable: approved,
            builder: (context, checked, _) => Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RaftCheckbox(
                  key: const ValueKey('feishu-bridge-enable-approved'),
                  value: checked,
                  onChanged: (next) => approved.value = next,
                ),
                const SizedBox(width: RaftSpace.x2),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => approved.value = !approved.value,
                    child: Text(
                      raftText(
                        context,
                        'I approved im:message.group_msg in the Feishu admin console',
                      ),
                      style: RaftTokens.of(
                        context,
                      ).scale(RaftTypeScale.callout, weight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
          confirmLabel: raftText(context, 'Enable'),
          confirmVariant: RaftButtonRecipeVariant.accent,
          confirmEnabled: approved,
          confirmKey: const ValueKey('feishu-bridge-enable-confirm'),
          onConfirm: () async {},
        ),
      );
      if (confirmed == true) {
        await widget.onEnable(target);
      }
    } finally {
      approved.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final chosen = _chosen;
    final count = chosen.length;
    final blocked = widget.blockedMinutes != null;
    return Column(
      key: const ValueKey('feishu-bridge-enable'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RaftSpace.x3,
      children: [
        const RaftSeparator(),
        Padding(
          padding: const EdgeInsets.only(top: RaftSpace.x4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: RaftSpace.x3,
            children: [
              Text(
                raftText(context, 'Enable sync'),
                style: t.scale(
                  RaftTypeScale.subhead,
                  weight: FontWeight.w600,
                  color: t.strong,
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: RaftSpace.x2,
                children: [
                  for (final pair in widget.pending)
                    Row(
                      key: ValueKey('feishu-bridge-enable-${pair.bindingId}'),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RaftCheckbox(
                          value: !_skipped.contains(pair.bindingId),
                          onChanged: widget.busy
                              ? null
                              : (checked) => setState(() {
                                  if (checked) {
                                    _skipped.remove(pair.bindingId);
                                  } else {
                                    _skipped.add(pair.bindingId);
                                  }
                                }),
                        ),
                        const SizedBox(width: RaftSpace.x2),
                        Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: widget.busy
                                ? null
                                : () => setState(() {
                                    if (_skipped.contains(pair.bindingId)) {
                                      _skipped.remove(pair.bindingId);
                                    } else {
                                      _skipped.add(pair.bindingId);
                                    }
                                  }),
                            child: Text(
                              widget.labelOf(pair),
                              style: t.scale(
                                RaftTypeScale.callout,
                                color: t.strong,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: RaftButton(
                  key: const ValueKey('feishu-bridge-enable-open'),
                  label: icuText(
                    context,
                    'Enable {count, plural, one {# pair} other {# pairs}}',
                    {'count': count},
                  ),
                  uiVariant: RaftButtonVariant.accent,
                  uiSize: RaftButtonSize.md,
                  onPressed:
                      widget.busy ||
                          !widget.outboundReady ||
                          blocked ||
                          count == 0
                      ? null
                      : () => unawaited(_open()),
                ),
              ),
              if (widget.outboundReady && blocked)
                Text(
                  icuText(
                    context,
                    'Too many requests. Try again in {minutes, plural, one {# minute} other {# minutes}}.',
                    {'minutes': widget.blockedMinutes},
                  ),
                  key: const ValueKey('feishu-bridge-enable-blocked'),
                  style: t.scale(RaftTypeScale.caption, color: t.muted),
                ),
              if (!widget.outboundReady)
                Text(
                  raftText(
                    context,
                    "Can't enable yet. If this doesn't clear, contact Raft support.",
                  ),
                  key: const ValueKey('feishu-bridge-outbound-unavailable'),
                  style: t.scale(RaftTypeScale.caption, color: t.muted),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
