import 'dart:convert';

class SearchContinuation {
  const SearchContinuation({
    this.cursor,
    this.incomplete = false,
    this.searchedThrough,
    this.tooBroad = false,
    this.relevanceFallback = false,
  });

  static const none = SearchContinuation();

  factory SearchContinuation.read(Object? data) {
    final map = data is Map ? data : const {};
    final rawCursor = map['nextCursor'];
    final cursor = rawCursor is String && rawCursor.isNotEmpty
        ? rawCursor
        : null;
    final through = map['searchedThrough'];
    return SearchContinuation(
      cursor: cursor,
      incomplete: cursor != null && map['incomplete'] == true,
      searchedThrough: cursor != null && through is String
          ? DateTime.tryParse(through)
          : null,
      tooBroad: map['relaxedSkipped'] == 'too_broad',
      relevanceFallback: map['relevanceFallback'] == 'too_broad',
    );
  }

  final String? cursor;
  final bool incomplete;
  final bool tooBroad, relevanceFallback;

  final DateTime? searchedThrough;

  bool get pending => incomplete && cursor != null;
}

class SearchContinuations {
  SearchContinuations(this._range);
  static const maxViews = 8;
  final String Function() _range;
  final _byView = <String, SearchContinuation>{};

  String _key(String view) {
    final decoded = jsonDecode(view) as List;
    final params = {...(decoded[1] as Map<String, dynamic>)}
      ..remove('after')
      ..remove('before');
    return jsonEncode([decoded[0], params, _range()]);
  }

  SearchContinuation of(String? view) => view == null
      ? SearchContinuation.none
      : _byView[_key(view)] ?? SearchContinuation.none;

  bool accept(String view, Object? answer) {
    final key = _key(view), next = SearchContinuation.read(answer);
    _byView.remove(key);
    if (next.cursor != null || next.tooBroad || next.relevanceFallback) {
      _byView[key] = next;
      while (_byView.length > maxViews) {
        _byView.remove(_byView.keys.first);
      }
    }
    return next.pending;
  }
}
