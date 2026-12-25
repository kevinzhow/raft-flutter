// Web v1.71.2 Settings › IM bridges › Feishu, for owners and admins
// (components/settings/FeishuBridgeDeliveries.tsx; F6d, design "飞书 bridge
// MVP" 5.6-5.7): the Feishu deliveries that wait on a person, apart by what
// is known of them — never sent and waiting for authorization, sent with an
// unknown outcome, failed — each timed from the server's `since`. Retry (a
// duplicate risk, acknowledged in its confirmation) and Skip (the message
// never reaches Feishu) act on exactly the head the confirmation was opened
// for. The card mounts this per connection and only while the person manages
// it.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/feishu_bridge_provisioning.dart';
import 'icu_message.dart';

typedef _Listing = ({
  List<FeishuBridgeDeliveryIssue> issues,
  String? nextAfter,
});

typedef _Pinned = ({String decision, FeishuBridgeDeliveryIssue issue});

const Map<String, String> _groupTitle = {
  'awaiting_authorization': 'Not sent, awaiting authorization ({count})',
  'outcome_unknown': 'Sent, outcome unknown ({count})',
  'failed': 'Failed ({count})',
};

const Map<String, String> _groupDescription = {
  'awaiting_authorization':
      'Raft sends these automatically once they can be sent.',
  'outcome_unknown': 'Feishu may already have these messages.',
  'failed': 'Raft stopped trying to send these messages.',
};

/// The head a confirmation was opened for: still on the list exactly as
/// shown, or it changed.
bool _sameHead(FeishuBridgeDeliveryIssue a, FeishuBridgeDeliveryIssue b) =>
    a.deliveryId == b.deliveryId &&
    a.bindingId == b.bindingId &&
    a.bindingEpoch == b.bindingEpoch &&
    a.kind == b.kind &&
    a.providerAttempts == b.providerAttempts &&
    a.leaseGeneration == b.leaseGeneration;

/// Pages added together, each delivery once (the latest page's copy of it).
List<FeishuBridgeDeliveryIssue> _merge(
  List<FeishuBridgeDeliveryIssue> current,
  List<FeishuBridgeDeliveryIssue> page,
) {
  final byId = {for (final issue in current) issue.deliveryId: issue};
  for (final issue in page) {
    byId[issue.deliveryId] = issue;
  }
  return byId.values.toList();
}

/// A confirmation still stands on this list: its head is listed exactly as
/// opened, and nobody has decided on it since.
String _stillOpen(_Pinned pinned, List<FeishuBridgeDeliveryIssue> issues) {
  final now = issues.where((i) => i.deliveryId == pinned.issue.deliveryId);
  if (now.isEmpty) return 'gone';
  final head = now.first;
  return _sameHead(head, pinned.issue) &&
          !head.retryRequested &&
          !head.skipRequested
      ? 'open'
      : 'changed';
}

class FeishuBridgeDeliveriesSection extends StatefulWidget {
  const FeishuBridgeDeliveriesSection({
    super.key,
    required this.client,
    required this.channelNames,
    required this.revision,
    required this.onAuthorityLost,
  });

  final FeishuBridgeProvisioningApi client;

  /// Raft channel names by id.
  final Map<String, String> channelNames;

  /// The card's latest read: a new one reads the list again.
  final Object? revision;

  /// The server refused this person the list or a decision: the card reads
  /// again and stops managing.
  final VoidCallback onAuthorityLost;

  @override
  State<FeishuBridgeDeliveriesSection> createState() =>
      _FeishuBridgeDeliveriesState();
}

class _FeishuBridgeDeliveriesState
    extends State<FeishuBridgeDeliveriesSection> {
  _Listing? _listing;
  bool _readFailed = false,
      _loadingMore = false,
      _busy = false,
      _changed = false;
  _Pinned? _confirming;
  // ignore: raft_lints/avoid_imperative_notice_state -- One notice code for the latest failed page read or decision, cleared by the next action or Close; no sentence is stored.
  String? _error;

  /// Bumped by every first-page read and on dispose: a page asked for before
  /// it answers for an older list and is dropped.
  int _generation = 0;
  bool _mounted = true;

  @override
  void initState() {
    super.initState();
    unawaited(_read());
  }

  @override
  void didUpdateWidget(FeishuBridgeDeliveriesSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.revision != oldWidget.revision) unawaited(_read());
  }

  @override
  void dispose() {
    _mounted = false;
    _generation += 1;
    super.dispose();
  }

  /// Show a list; a confirmation it no longer bears out is dropped, not just
  /// hidden: its head changed or someone decided on it (said), or it is no
  /// longer listed.
  void _show(_Listing? next) {
    final pinned = _confirming;
    setState(() => _listing = next);
    if (pinned == null) return;
    final verdict = next == null ? 'gone' : _stillOpen(pinned, next.issues);
    if (verdict == 'open') return;
    setState(() {
      _confirming = null;
      if (verdict == 'changed') _changed = true;
    });
  }

  bool _refused(Object cause) {
    if (!isFeishuBridgeAuthorityRefused(cause) &&
        !isFeishuBridgeAccessRefused(cause)) {
      return false;
    }
    _generation += 1;
    setState(() => _confirming = null);
    _show(null);
    widget.onAuthorityLost();
    return true;
  }

  Future<void> _read() async {
    // A new first page takes over: a next page still out answers for the old
    // list (dropped), and paging starts again from this one.
    _generation += 1;
    final mine = _generation;
    if (mounted) setState(() => _loadingMore = false);
    try {
      final page = await widget.client.listDeliveries(null);
      if (!_mounted || mine != _generation) return;
      _show((
        issues: _merge(const [], page.deliveries),
        nextAfter: page.nextAfter,
      ));
      if (mounted) setState(() => _readFailed = false);
    } catch (cause) {
      if (!_mounted || mine != _generation || _refused(cause)) return;
      // A passing failure keeps the list shown; with nothing shown yet, say
      // so.
      if (mounted) setState(() => _readFailed = true);
    }
  }

  Future<void> _showMore() async {
    final after = _listing?.nextAfter;
    if (after == null) return;
    final mine = _generation;
    setState(() {
      _loadingMore = true;
      _error = null;
    });
    try {
      final page = await widget.client.listDeliveries(after);
      final current = _listing;
      if (!_mounted || mine != _generation || current == null) return;
      _show((
        issues: _merge(current.issues, page.deliveries),
        nextAfter: page.nextAfter,
      ));
    } catch (cause) {
      if (!_mounted || mine != _generation || _refused(cause)) return;
      if (mounted) setState(() => _error = feishuBridgeErrorMessageId(cause));
    } finally {
      if (_mounted && mine == _generation) {
        setState(() => _loadingMore = false);
      }
    }
  }

  Future<void> _ask(String decision, FeishuBridgeDeliveryIssue issue) {
    setState(() {
      _changed = false;
      _confirming = (decision: decision, issue: issue);
    });
    return _openConfirm();
  }

  Future<void> _openConfirm() async {
    final pinned = _confirming;
    if (pinned == null) return;
    final skip = pinned.decision == 'skip';
    final channel = _channelOf(context, pinned.issue);
    final confirmed = await showRaftDialog<bool>(
      context: context,
      builder: (_) => RaftConfirmDialog(
        title: icuText(
          context,
          skip
              ? 'Skip this message in {channel}?'
              : 'Send this message in {channel} to Feishu again?',
          {'channel': channel},
        ),
        message: raftText(
          context,
          skip
              ? "Raft won't send it to Feishu and moves on to the channel's next messages. A copy that already reached Feishu stays there."
              : 'If an earlier attempt reached Feishu, the group will show this message twice.',
        ),
        confirmLabel: raftText(context, skip ? 'Skip' : 'Send again'),
        confirmVariant: skip
            ? RaftButtonRecipeVariant.danger
            : RaftButtonRecipeVariant.accent,
        confirmKey: const ValueKey('feishu-bridge-delivery-confirm'),
        onConfirm: () async {},
      ),
    );
    if (confirmed != true || !mounted) {
      if (mounted && _confirming == pinned) {
        setState(() => _confirming = null);
      }
      return;
    }
    await _decide(pinned);
  }

  Future<void> _decide(_Pinned target) async {
    setState(() {
      _confirming = null;
      _busy = true;
      _changed = false;
      _error = null;
    });
    try {
      await widget.client.decideDelivery(target.decision, target.issue);
    } catch (cause) {
      if (!_mounted || _refused(cause)) return;
      // The head moved on since the page was read: read again; the person
      // chooses again.
      if (feishuBridgeRefusalCode(cause) == 'feishu_state_changed') {
        setState(() => _changed = true);
      } else {
        setState(() => _error = feishuBridgeErrorMessageId(cause));
      }
    } finally {
      if (_mounted) setState(() => _busy = false);
    }
    if (_mounted) await _read();
  }

  String _channelOf(BuildContext context, FeishuBridgeDeliveryIssue issue) {
    final name = widget.channelNames[issue.raftChannelId];
    return name == null
        ? raftText(context, 'a Raft channel')
        : raftFormat(context, '#{name}', {'name': name});
  }

  String _since(BuildContext context, String iso) {
    final at = DateTime.tryParse(iso)?.toLocal();
    if (at == null) return iso;
    return DateFormat.MMMd(Localizations.localeOf(context).toLanguageTag())
        .add_Hm()
        .format(at);
  }

  List<({String kind, List<FeishuBridgeDeliveryIssue> issues})> _groups(
    List<FeishuBridgeDeliveryIssue>? issues,
  ) => [
    for (final kind in FeishuBridgeDeliveryIssue.kinds)
      if ((issues ?? const <FeishuBridgeDeliveryIssue>[])
              .where((issue) => issue.kind == kind)
              .toList()
          case final found when found.isNotEmpty)
        (
          kind: kind,
          // Oldest first: within a channel the earliest holds the ones after
          // it.
          issues: [...found]..sort((a, b) => a.since.compareTo(b.since)),
        ),
  ];

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final listing = _listing;
    final changed = _changed;
    final error = _error;
    // Nothing waits (every page read, none left): no section at all.
    if (listing != null &&
        listing.issues.isEmpty &&
        listing.nextAfter == null &&
        !changed &&
        error == null) {
      return const SizedBox.shrink();
    }
    if (listing == null && !_readFailed) return const SizedBox.shrink();
    final groups = _groups(listing?.issues);
    return Column(
      key: const ValueKey('feishu-bridge-deliveries'),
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
                raftText(context, 'Feishu deliveries that need attention'),
                key: const ValueKey('feishu-bridge-deliveries-title'),
                style: t.scale(
                  RaftTypeScale.subhead,
                  weight: FontWeight.w600,
                  color: t.strong,
                ),
              ),
              if (changed)
                RaftBanner(
                  key: const ValueKey('feishu-bridge-delivery-changed'),
                  status: RaftBannerRecipeStatus.warning,
                  size: RaftBannerRecipeSize.sm,
                  glyph: RaftGlyph.alertTriangle,
                  description: raftText(
                    context,
                    'This delivery changed. Check the list and choose again.',
                  ),
                  onClose: () => setState(() => _changed = false),
                  closeLabel: raftText(context, 'Close'),
                ),
              if (error != null)
                RaftBanner(
                  key: const ValueKey('feishu-bridge-delivery-error'),
                  status: RaftBannerRecipeStatus.warning,
                  size: RaftBannerRecipeSize.sm,
                  glyph: RaftGlyph.alertTriangle,
                  description: raftText(context, error),
                  onClose: () => setState(() => _error = null),
                  closeLabel: raftText(context, 'Close'),
                ),
              if (listing == null && _readFailed)
                RaftBanner(
                  key: const ValueKey('feishu-bridge-deliveries-read-failed'),
                  status: RaftBannerRecipeStatus.warning,
                  size: RaftBannerRecipeSize.sm,
                  glyph: RaftGlyph.alertTriangle,
                  description: raftText(
                    context,
                    "Couldn't read the Feishu deliveries.",
                  ),
                  actions: [
                    RaftButton(
                      label: raftText(context, 'Try again'),
                      uiVariant: RaftButtonVariant.outline,
                      uiSize: RaftButtonSize.md,
                      onPressed: () => unawaited(_read()),
                    ),
                  ],
                ),
              if (listing != null &&
                  listing.issues.isEmpty &&
                  listing.nextAfter != null)
                Text(
                  raftText(
                    context,
                    'No deliveries that need attention so far. Load more to keep looking.',
                  ),
                  key: const ValueKey('feishu-bridge-deliveries-none-yet'),
                  style: t.scale(RaftTypeScale.caption, color: t.muted),
                ),
              for (final group in groups)
                Column(
                  key: ValueKey('feishu-bridge-deliveries-${group.kind}'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: RaftSpace.x2,
                  children: [
                    Text(
                      raftFormat(
                        context,
                        _groupTitle[group.kind] ?? '{count}',
                        {'count': group.issues.length},
                      ),
                      style: t.scale(
                        RaftTypeScale.footnote,
                        weight: FontWeight.w600,
                        color: t.strong,
                      ),
                    ),
                    Text(
                      raftText(context, _groupDescription[group.kind] ?? ''),
                      style: t.scale(RaftTypeScale.caption, color: t.muted),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: RaftSpace.x2,
                      children: [
                        for (final issue in group.issues)
                          _DeliveryRow(
                            key: ValueKey(
                              'feishu-bridge-delivery-${issue.deliveryId}',
                            ),
                            issue: issue,
                            channel: _channelOf(context, issue),
                            since: _since(context, issue.since),
                            busy: _busy,
                            onAsk: _ask,
                          ),
                      ],
                    ),
                  ],
                ),
              if (listing?.nextAfter != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: RaftButton(
                    key: const ValueKey('feishu-bridge-deliveries-more'),
                    label: raftText(
                      context,
                      _loadingMore ? 'Loading…' : 'Load more',
                    ),
                    uiVariant: RaftButtonVariant.outline,
                    uiSize: RaftButtonSize.sm,
                    onPressed: _loadingMore
                        ? null
                        : () => unawaited(_showMore()),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DeliveryRow extends StatelessWidget {
  const _DeliveryRow({
    super.key,
    required this.issue,
    required this.channel,
    required this.since,
    required this.busy,
    required this.onAsk,
  });

  final FeishuBridgeDeliveryIssue issue;
  final String channel, since;
  final bool busy;
  final Future<void> Function(String decision, FeishuBridgeDeliveryIssue issue)
  onAsk;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final decided = issue.retryRequested || issue.skipRequested;
    // A retry of a head that never left is refused: it goes out by itself
    // once it can be sent.
    final canRetry = issue.kind != 'awaiting_authorization';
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
                  channel,
                  style: t.scale(
                    RaftTypeScale.callout,
                    weight: FontWeight.w600,
                    color: t.strong,
                  ),
                ),
                Text(
                  since,
                  style: t.scale(RaftTypeScale.footnote, color: t.strong),
                ),
              ],
            ),
          ),
          const SizedBox(width: RaftSpace.x3),
          if (decided)
            Text(
              raftText(
                context,
                issue.skipRequested ? 'Will skip' : 'Will send again',
              ),
              key: const ValueKey('feishu-bridge-delivery-requested'),
              style: t.scale(RaftTypeScale.caption, color: t.muted),
            )
          else
            Wrap(
              spacing: RaftSpace.x1,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (canRetry)
                  RaftButton(
                    key: const ValueKey('feishu-bridge-delivery-retry'),
                    label: raftText(context, 'Send again'),
                    uiVariant: RaftButtonVariant.outline,
                    uiSize: RaftButtonSize.sm,
                    onPressed: busy
                        ? null
                        : () => unawaited(onAsk('retry', issue)),
                  ),
                RaftButton(
                  key: const ValueKey('feishu-bridge-delivery-skip'),
                  label: raftText(context, 'Skip'),
                  uiVariant: RaftButtonVariant.ghost,
                  uiSize: RaftButtonSize.sm,
                  onPressed: busy
                      ? null
                      : () => unawaited(onAsk('skip', issue)),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
