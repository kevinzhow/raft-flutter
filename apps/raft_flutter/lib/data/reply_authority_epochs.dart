import 'dart:convert';

final class ReplyAuthorityEpochs {
  int _all = 0;

  final Map<String, int> _channels = {};

  String token(String identity, String? channelId) =>
      jsonEncode([identity, _all, channelId, _channels[channelId] ?? 0]);

  void invalidateChannel(String id) {
    _channels[id] = (_channels[id] ?? 0) + 1;
  }

  void invalidateAll() {
    _all++;
  }
}
