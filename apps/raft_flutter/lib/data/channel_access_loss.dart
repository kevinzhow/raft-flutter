import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';

class ChannelAccessLoss extends ChangeNotifier {
  ChannelAccessLoss._(this.client);
  final RaftClient client;

  static final _of = Expando<ChannelAccessLoss>('channel access loss');

  static ChannelAccessLoss of(RaftClient client) =>
      _of[client] ??= ChannelAccessLoss._(client);

  static const denials = {
    403: {'Access denied', 'You do not have access to this channel'},
    404: {'Channel not found or not visible', 'Channel not found'},
  };

  static bool isDenial(Object error) =>
      error is RaftApiException &&
      error.structured &&
      error.code == null &&
      (denials[error.status]?.contains(error.message) ?? false);

  String? _scope;
  final _lost = <String>{};
  final _unavailable = <String>{};

  void _synchronize() {
    final scope = '${client.origin}|${client.user?.id}|${client.serverId}';
    if (_scope == scope) return;
    _scope = scope;
    _lost.clear();
    _unavailable.clear();
  }

  bool isLost(String? channelId) {
    _synchronize();
    return channelId != null && _lost.contains(channelId);
  }

  bool isUnavailable(String? channelId) {
    _synchronize();
    return channelId != null && _unavailable.contains(channelId);
  }

  void noteReadError(String? channelId, Object error) {
    _synchronize();
    if (channelId == null || !isDenial(error) || !_lost.add(channelId)) return;
    notifyListeners();
  }

  void noteOpenResult(String channelId, Object? error) {
    _synchronize();
    final changed = error != null && isDenial(error)
        ? _unavailable.add(channelId)
        : _unavailable.remove(channelId);
    if (changed) notifyListeners();
  }

  void clear(String channelId) {
    _synchronize();
    final a = _lost.remove(channelId), b = _unavailable.remove(channelId);
    if (a || b) notifyListeners();
  }

  Future<void> applyScopeChange(String channelId, String op) async {
    if (op == 'added') return clear(channelId);
    try {
      await client.get('/channels/${Uri.encodeComponent(channelId)}');
      clear(channelId);
    } catch (error) {
      noteReadError(channelId, error);
    }
  }
}
