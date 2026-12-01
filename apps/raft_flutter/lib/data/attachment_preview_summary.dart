import 'dart:async';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:raft_client/raft_client.dart';

typedef PreviewQuery = Future<dynamic> Function(
  String path, {
  Map<String, dynamic>? query,
});

class AttachmentPreviewSummary {
  const AttachmentPreviewSummary({
    required this.kind,
    this.rows = 0,
    this.columns = 0,
    this.truncated = false,
    this.files = 0,
    this.hunks = 0,
    this.additions = 0,
    this.deletions = 0,
  });

  final String kind;

  final int rows, columns;

  final bool truncated;

  final int files, hunks, additions, deletions;

  bool get isDiff => kind == 'diff';

  static AttachmentPreviewSummary? parse(dynamic response) {
    if (response is! Map || response['status'] != 'ok') return null;
    final data = response['data'];
    if (data is! Map) return null;
    final kind = data['kind'];
    int count(dynamic value) =>
        value is num && value.isFinite ? value.toInt() : 0;
    switch (kind) {
      case 'diff':
        final stats = data['stats'];
        if (stats is! Map) return null;
        return AttachmentPreviewSummary(
          kind: 'diff',
          files: count(stats['files']),
          hunks: count(stats['hunks']),
          additions: count(stats['additions']),
          deletions: count(stats['deletions']),
        );
      case 'csv':
        return AttachmentPreviewSummary(
          kind: 'csv',
          rows: data['rowsShown'] is num
              ? count(data['rowsShown'])
              : data['rows'] is List
              ? (data['rows'] as List).length
              : 0,
          columns: count(data['columnCount']),
          truncated: response['truncated'] == true,
        );
      case 'xlsx' || 'markdown' || 'text' || 'pdf':
        return AttachmentPreviewSummary(
          kind: kind as String,
          truncated: response['truncated'] == true,
        );
    }
    return null;
  }
}

class AttachmentPreviewSummaries {
  AttachmentPreviewSummaries._(this._query);

  static final _all = Expando<AttachmentPreviewSummaries>('preview summaries');

  static AttachmentPreviewSummaries of(Object owner, PreviewQuery query) =>
      _all[owner] ??= AttachmentPreviewSummaries._(query);

  @visibleForTesting
  static AttachmentPreviewSummaries testing(PreviewQuery query) =>
      AttachmentPreviewSummaries._(query);

  final PreviewQuery _query;
  final _cache = <String, AttachmentPreviewSummary?>{};
  final _flights = <String, Future<AttachmentPreviewSummary?>>{};

  AttachmentPreviewSummary? cached(String attachmentId) => _cache[attachmentId];

  Future<AttachmentPreviewSummary?> fetch(String attachmentId) {
    if (_cache.containsKey(attachmentId)) {
      return Future.value(_cache[attachmentId]);
    }
    return _flights[attachmentId] ??= _load(attachmentId).whenComplete(() {
      _flights.remove(attachmentId);
    });
  }

  Future<AttachmentPreviewSummary?> _load(String attachmentId) async {
    try {
      final response = await _query(
        '/attachments/$attachmentId/preview',
        query: const {'view': 'summary'},
      );
      final summary = AttachmentPreviewSummary.parse(response);
      final transient =
          response is Map &&
          response['status'] == 'unsupported' &&
          response['reason'] == 'unavailable';
      if (!transient) _cache[attachmentId] = summary;
      return summary;
    } on RaftApiException {
      return null;
    } catch (_) {
      return null;
    }
  }
}
