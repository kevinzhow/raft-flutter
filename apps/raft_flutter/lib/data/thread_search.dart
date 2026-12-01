import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';

@immutable
class WorkspaceThreadIdentity {
  const WorkspaceThreadIdentity({
    required this.parentChannelId,
    required this.parentMessageId,
    this.focusedMessageId,
    this.taskId,
  });
  final String parentChannelId, parentMessageId;
  final String? focusedMessageId;

  final String? taskId;
}

abstract interface class ThreadSearchAuthority {
  RaftClient get client;
  String? get threadChannelId;
  WorkspaceThreadIdentity? get threadIdentity;
  RaftMessage? get presentedThreadParent;
  List<RaftMessage> get replies;
  bool get threadHasMore;
  Future<void> openThreadIdentity({
    required String parentChannelId,
    required String parentMessageId,
    String? focusedMessageId,
    String? initialThreadChannelId,
    bool navigate = true,
  });
}

const threadSearchHydrationDebounce = Duration(milliseconds: 250);

String normalizeThreadSearchQuery(String query) => query.trim().toLowerCase();

String normalizeThreadSearchSelectionText(String text) =>
    text.replaceAll(RegExp(r'\s+'), ' ').trim();

List<String> threadSearchMatches(Iterable<RaftMessage> messages, String query) {
  final needle = normalizeThreadSearchQuery(query);
  if (needle.isEmpty) return const [];
  return [
    for (final m in messages)
      if (m.id.isNotEmpty &&
          '${m.string('senderName')}\n${m.content}'.toLowerCase().contains(
            needle,
          ))
        m.id,
  ];
}

class ThreadSearch extends ChangeNotifier {
  ThreadSearch(this.w, {this.hasNewer});
  final ThreadSearchAuthority w;
  final bool Function()? hasNewer;

  Object? _threadScope;
  bool _open = false;
  String _query = '';
  int _activeIndex = 0;
  Object? _hydratedScope, _loadingScope;
  List<RaftMessage> _corpus = const [];
  Timer? _debounce;
  bool _disposed = false;

  int focusRequest = 0;

  Object? get _currentScope {
    final id = w.threadChannelId;
    if (id == null) return null;
    return (w.client.generation, w.client.serverId, w.client.user?.id, id);
  }

  bool get _isCurrent => _threadScope != null && _threadScope == _currentScope;

  bool get isOpen => _isCurrent && _open;
  String get query => _isCurrent ? _query : '';
  bool get loading => _loadingScope != null && _loadingScope == _currentScope;

  List<RaftMessage> get searchable {
    final parent = w.presentedThreadParent;
    final replies = _hydratedScope != null && _hydratedScope == _currentScope
        ? _corpus
        : w.replies;
    return [?parent, ...replies];
  }

  List<String> get matches => threadSearchMatches(searchable, query);

  int get activeIndex {
    final count = matches.length;
    if (count == 0) return 0;
    final raw = _isCurrent ? _activeIndex : 0;
    return raw < count ? raw : count - 1;
  }

  String? get activeMessageId {
    if (!isOpen) return null;
    final list = matches;
    return list.isEmpty ? null : list[activeIndex];
  }

  String countLabel(String loadingLabel) {
    if (normalizeThreadSearchQuery(query).isEmpty) return '';
    if (loading) return loadingLabel;
    final count = matches.length;
    return count > 0 ? '${activeIndex + 1}/$count' : '0/0';
  }

  void _emit() {
    if (!_disposed) notifyListeners();
  }

  void open([String? seed]) {
    final scope = _currentScope;
    if (scope == null) return;
    final text = seed == null ? '' : normalizeThreadSearchSelectionText(seed);
    final same = _threadScope == scope;
    _threadScope = scope;
    _open = true;
    _query = text.isNotEmpty ? text : (same ? _query : '');
    _activeIndex = text.isNotEmpty ? 0 : (same ? _activeIndex : 0);
    focusRequest++;
    _scheduleHydration();
    _emit();
  }

  void close() {
    _open = false;
    _debounce?.cancel();
    _emit();
  }

  void setQuery(String value) {
    final scope = _currentScope;
    if (scope == null) return;
    _threadScope = scope;
    _open = true;
    _query = value;
    _activeIndex = 0;
    _scheduleHydration();
    _emit();
  }

  void step(int direction) {
    final count = matches.length;
    if (count == 0) return;
    _threadScope = _currentScope;
    _activeIndex = (activeIndex + direction + count) % count;
    _emit();
  }

  void _scheduleHydration() {
    _debounce?.cancel();
    if (!isOpen || normalizeThreadSearchQuery(_query).isEmpty) return;
    _debounce = Timer(threadSearchHydrationDebounce, hydrate);
  }

  Future<void> hydrate() async {
    final id = w.threadChannelId;
    final scope = _currentScope;
    if (_disposed ||
        id == null ||
        scope == null ||
        _hydratedScope == scope ||
        _loadingScope == scope) {
      return;
    }
    _loadingScope = scope;
    _emit();
    try {
      final corpus = await _loadCorpus(id, scope);
      if (!_disposed && _currentScope == scope && corpus != null) {
        _hydratedScope = scope;
        _corpus = corpus;
      }
    } catch (_) {
    } finally {
      if (_loadingScope == scope) _loadingScope = null;
      _emit();
    }
  }

  Future<List<RaftMessage>?> _loadCorpus(String id, Object scope) async {
    const limit = 100;
    var rows = _byDisplay([...w.replies]);
    var hasMore = w.threadHasMore;
    var hasNewer =
        this.hasNewer?.call() ?? (w.threadIdentity?.focusedMessageId != null);
    List<RaftMessage> page(Map<String, dynamic> data) => [
      for (final row in (data['messages'] as List? ?? const []))
        if (row is Map && row['channelId'] == id)
          RaftMessage(Map<String, dynamic>.from(row)),
    ];
    while (hasMore && rows.isNotEmpty) {
      final minSeq = rows.map((m) => m.seq).reduce((a, b) => a < b ? a : b);
      if (minSeq <= BigInt.zero) break;
      final older = page(
        await w.client.messagePage(id, limit: limit, before: minSeq),
      );
      if (_disposed || _currentScope != scope) return null;
      if (!older.any((row) => row.seq < minSeq)) break;
      rows = _byDisplay(_merge(rows, older));
      hasMore = older.length >= limit;
    }
    while (hasNewer && rows.isNotEmpty) {
      final maxSeq = rows.map((m) => m.seq).reduce((a, b) => a > b ? a : b);
      if (maxSeq <= BigInt.zero) break;
      final newer = page(
        await w.client.messagePage(id, limit: limit, after: maxSeq),
      );
      if (_disposed || _currentScope != scope) return null;
      if (!newer.any((row) => row.seq > maxSeq)) break;
      rows = _byDisplay(_merge(rows, newer));
      hasNewer = newer.length >= limit;
    }
    return rows;
  }

  static List<RaftMessage> _merge(
    List<RaftMessage> current,
    List<RaftMessage> incoming,
  ) {
    final byId = {for (final m in current) m.id: m};
    for (final m in incoming) {
      byId.putIfAbsent(m.id, () => m);
    }
    return byId.values.toList();
  }

  static List<RaftMessage> _byDisplay(List<RaftMessage> rows) => rows
    ..sort((a, b) {
      final bySeq = a.seq.compareTo(b.seq);
      if (bySeq != 0) return bySeq;
      return (a.createdAt ?? DateTime(0)).compareTo(b.createdAt ?? DateTime(0));
    });

  Future<bool> ensureVisible(String messageId) async {
    final id = w.threadChannelId;
    final identity = w.threadIdentity;
    if (id == null || identity == null) return false;
    if (messageId == identity.parentMessageId) return true;
    if (w.replies.any((m) => m.id == messageId)) return true;
    await w.openThreadIdentity(
      parentChannelId: identity.parentChannelId,
      parentMessageId: identity.parentMessageId,
      focusedMessageId: messageId,
      initialThreadChannelId: id,
      navigate: false,
    );
    return false;
  }

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    super.dispose();
  }
}
