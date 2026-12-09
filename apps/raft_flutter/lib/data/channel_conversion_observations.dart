import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';

import 'device_preferences.dart';

/// Retains the identity of an unconfirmed Retry or Cancel on this device.
/// A receipt still comes from the coordinator.
class ChannelConversionObservations {
  const ChannelConversionObservations._(this._key, this._onChanged);

  final String? _key;
  final VoidCallback? _onChanged;

  factory ChannelConversionObservations.forChannel(
    RaftClient client,
    String? serverId,
    String channelId, {
    VoidCallback? onChanged,
  }) {
    final userId = client.user?.id;
    return ChannelConversionObservations._(
      userId == null || serverId == null
          ? null
          : 'raft:conversion-observation:v1:${jsonEncode([client.origin, userId, serverId, channelId])}',
      onChanged,
    );
  }

  ConversionObservation? get pending {
    final scope = _key;
    if (scope == null) return null;
    final raw = DevicePreferences.current?.getString(scope);
    if (raw == null) return null;
    try {
      final value = jsonDecode(raw);
      if (value is! Map ||
          value['token'] is! String ||
          !const {'retry', 'cancel'}.contains(value['kind'])) {
        return null;
      }
      return ConversionObservation(
        token: value['token'] as String,
        kind: value['kind'] as String,
        baselineJobId: value['jobId'] as String,
        baselineJobStatus: value['jobStatus'] as String,
        previousCommandId: value['previousCommandId'] as String?,
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  Future<bool> begin(ConversionObservation observation) async {
    final scope = _key;
    if (scope == null) return false;
    final prefs = DevicePreferences.current ?? await DevicePreferences.load();
    if (prefs == null || pending != null) return false;
    try {
      final saved = await prefs.setString(
        scope,
        jsonEncode({
          'token': observation.token,
          'kind': observation.kind,
          'jobId': observation.baselineJobId,
          'jobStatus': observation.baselineJobStatus,
          'previousCommandId': observation.previousCommandId,
        }),
      );
      if (saved) {
        _onChanged?.call();
        return true;
      }
    } catch (_) {
      // A failed storage write prevents dispatch.
    }
    await finish(observation);
    return false;
  }

  Future<void> finish(ConversionObservation observation) async {
    final scope = _key;
    if (scope == null || pending?.token != observation.token) return;
    try {
      await DevicePreferences.current?.remove(scope);
      _onChanged?.call();
    } catch (_) {
      // A retained token is reconciled from the coordinator's next receipt.
    }
  }
}

bool channelConversionUnsettled(
  RaftClient client,
  String? serverId,
  RaftChannel channel,
) {
  final local = ChannelConversionObservations.forChannel(
    client,
    serverId,
    channel.id,
  ).pending;
  try {
    final receipt = ChannelConversionSnapshot.from(channel.json);
    return receipt.active ||
        receipt.job['status'] == 'failed' ||
        local != null && !local.settles(receipt);
  } on FormatException {
    return true;
  }
}

bool channelConversionSendingPaused(
  RaftClient client,
  String? serverId,
  RaftChannel? channel,
) =>
    channel != null &&
    channelConversionBlocksSending(
      channel.json,
      observation: ChannelConversionObservations.forChannel(
        client,
        serverId,
        channel.id,
      ).pending,
    );
