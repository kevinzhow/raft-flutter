import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/im_bridge_link_display.dart';
import 'package:raft_flutter/data/im_bridges.dart';

ImBridgeLink _link({
  String provider = 'slack',
  String status = 'syncing',
  String? reason,
}) => ImBridgeLink(
  provider: provider,
  raftChannelId: 'c1',
  remoteId: 'C1',
  remoteName: 'general',
  status: status,
  reason: reason,
  bindingId: 'b1',
  bindingEpoch: 1,
);

void main() {
  test('a syncing link has no badge, reason or action', () {
    final display = imBridgeLinkDisplay(_link(), pausable: false);
    expect(display.badge, isNull);
    expect(display.reason, isNull);
    expect(display.action, isNull);
    expect(display.needsManager, isFalse);
  });

  test('waiting codes pick their group, sentence and step', () {
    final enableOnly = imBridgeWaitingDisplay('provisioning_preflight_passed');
    expect(enableOnly.group, 5);
    expect(enableOnly.reason, isNull);
    expect(enableOnly.action, ImBridgeLinkAction.enable);
    expect(imBridgeWaitingDisplay(null).action, ImBridgeLinkAction.enable);
    for (final code in [
      'provider_needs_attention',
      'im_bridge_provider_needs_attention',
      'callback_unverified',
      'feishu_group_msg_statement_required',
    ]) {
      final d = imBridgeWaitingDisplay(code);
      expect(d.group, 2, reason: code);
      expect(d.action, ImBridgeLinkAction.openConnection, reason: code);
    }
    final bot = imBridgeWaitingDisplay('feishu_bot_not_in_chat');
    expect(bot.group, 3);
    expect(bot.action, ImBridgeLinkAction.enable);
    expect(
      bot.reason,
      'Add the bot to the Feishu group{remoteQ}, then enable.',
    );
    final external = imBridgeWaitingDisplay('feishu_chat_external');
    expect(external.group, 4);
    expect(external.action, ImBridgeLinkAction.change);
    final archived = imBridgeWaitingDisplay('channel_archived');
    expect(archived.group, 4);
    expect(archived.action, ImBridgeLinkAction.disconnect);
    final later = imBridgeWaitingDisplay('some_future_code');
    expect(later.group, 1);
    expect(later.action, ImBridgeLinkAction.retry);
    expect(later.reason, "Can't start syncing yet. Try again in a moment.");
  });

  test('a pending link says Waiting to enable and carries its step', () {
    final pending = imBridgeLinkDisplay(
      _link(status: 'pending', reason: 'bot_not_in_chat'),
      pausable: false,
    );
    expect(pending.badge, (label: 'Waiting to enable', variant: 'warning'));
    expect(pending.action, ImBridgeLinkAction.enable);
    expect(pending.needsManager, isTrue);
  });

  test('paused links carry their reason and next step', () {
    final manager = imBridgeLinkDisplay(
      _link(status: 'paused', reason: 'manager_paused'),
      pausable: false,
    );
    expect(manager.badge!.variant, 'muted');
    expect(manager.reason, 'Paused by an owner or admin');
    expect(manager.action, isNull);
    expect(manager.needsManager, isFalse);

    final slackRemoved = imBridgeLinkDisplay(
      _link(status: 'paused', reason: 'provider_bot_removed'),
      pausable: false,
    );
    expect(slackRemoved.action, ImBridgeLinkAction.openConnection);
    expect(slackRemoved.reason, contains('removed from {remote} in Slack'));

    final feishuRemoved = imBridgeLinkDisplay(
      _link(
        provider: 'feishu',
        status: 'paused',
        reason: 'provider_bot_removed',
      ),
      pausable: true,
    );
    expect(feishuRemoved.action, ImBridgeLinkAction.resume);

    final deleted = imBridgeLinkDisplay(
      _link(status: 'paused', reason: 'provider_channel_deleted'),
      pausable: false,
    );
    expect(deleted.action, ImBridgeLinkAction.change);
    expect(deleted.reason, 'The {remote} was deleted in Slack');

    final credentials = imBridgeLinkDisplay(
      _link(status: 'paused', reason: 'provider_credentials_invalid'),
      pausable: false,
    );
    expect(credentials.action, ImBridgeLinkAction.openConnection);
    expect(credentials.reason, 'The {provider} connection needs attention.');

    final other = imBridgeLinkDisplay(
      _link(status: 'paused', reason: 'operator_paused'),
      pausable: true,
    );
    expect(other.reason, isNull);
    expect(other.action, ImBridgeLinkAction.resume);
  });

  test('a stuck link opens its connection', () {
    final stuck = imBridgeLinkDisplay(_link(status: 'stuck'), pausable: false);
    expect(stuck.badge, (label: 'Sync blocked', variant: 'warning'));
    expect(stuck.action, ImBridgeLinkAction.openConnection);
    expect(stuck.reason, contains("{provider}"));
  });

  test('a pending link carries the last Enable answer for its binding', () {
    final link = _link(
      status: 'pending',
      reason: 'provisioning_preflight_pending',
    );
    const answer = (
      bindingId: 'b1',
      bindingEpoch: 1,
      reason: 'bot_not_in_chat',
    );
    expect(imBridgePendingReason(link, answer), 'bot_not_in_chat');
    expect(withImBridgeWaitingAnswer(link, answer).reason, 'bot_not_in_chat');
    const otherEpoch = (
      bindingId: 'b1',
      bindingEpoch: 2,
      reason: 'bot_not_in_chat',
    );
    expect(imBridgePendingReason(link, otherEpoch), link.reason);
    expect(
      identical(withImBridgeWaitingAnswer(link, otherEpoch), link),
      isTrue,
    );
    // A syncing link never takes the waiting answer.
    final syncing = _link(reason: null);
    expect(imBridgePendingReason(syncing, answer), isNull);
  });

  test('action labels are the Web catalog keys', () {
    expect(imBridgeLinkActionLabels[ImBridgeLinkAction.enable], 'Enable');
    expect(
      imBridgeLinkActionLabels[ImBridgeLinkAction.openConnection],
      'Open {provider} connection',
    );
    expect(imBridgeLinkActionLabels[ImBridgeLinkAction.resume], 'Resume');
  });
}
