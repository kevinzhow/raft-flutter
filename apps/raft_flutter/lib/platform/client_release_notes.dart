import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/search_memory.dart';
import 'app_update.dart' show AppRelease, AppUpdateFetcher;

class ClientReleaseNotes {
  ClientReleaseNotes({
    required this.fetch,
    SearchMemoryStorage? storage,
    DateTime Function()? clock,
    this.maxAge = const Duration(hours: 6),
    this.appBuild,
  }) : storage = storage ?? PreferencesSearchMemoryStorage(),
       _clk = clock ?? DateTime.now;

  static const url =
      '${AppRelease.repository}/releases/latest/download/release-notes.json';
  static const storageKey = 'raft:release-notes:v1';

  final AppUpdateFetcher fetch;
  final SearchMemoryStorage storage;
  final DateTime Function() _clk;
  final Duration maxAge;
  final int? appBuild;
  Future<List<RaftReleaseNote>>? _in, _dl;
  DateTime? _at;

  Future<List<RaftReleaseNote>> load({
    bool force = false,
    String? requireTag,
  }) => _in ??= _load(force, requireTag).whenComplete(() => _in = null);

  Future<List<RaftReleaseNote>?> cached() async => (await _read())?.n;

  Future<List<RaftReleaseNote>> refresh({Duration minAge = Duration.zero}) {
    final at = _at, now = _clk();
    if (minAge > Duration.zero &&
        _dl == null &&
        at != null &&
        !now.isBefore(at) &&
        now.difference(at) < minAge) {
      return cached().then((n) => n ?? const []);
    }
    return _fetch();
  }

  Future<List<RaftReleaseNote>> _fetch() =>
      _dl ??= _fetchStore().whenComplete(() => _dl = null);

  Future<List<RaftReleaseNote>> _fetchStore() async {
    final now = _clk(), body = await fetch(Uri.parse(url));
    if (body == null) return await cached() ?? const [];
    final notes = parseClientReleaseNotes(body);
    _at = now;
    try {
      await storage.write(
        storageKey,
        jsonEncode({
          'fetchedAt': now.millisecondsSinceEpoch,
          'body': body,
          'appBuild': ?appBuild,
        }),
      );
    } catch (_) {}
    return notes;
  }

  Future<({List<RaftReleaseNote> n, DateTime? at, int? b})?> _read() async {
    try {
      final raw = await storage.read(storageKey);
      final d = raw == null ? null : jsonDecode(raw);
      if (d is Map && d['body'] is String) {
        final at = d['fetchedAt'], by = d['appBuild'];
        return (
          n: parseClientReleaseNotes(d['body'] as String),
          at: at is int ? DateTime.fromMillisecondsSinceEpoch(at) : null,
          b: by is int ? by : null,
        );
      }
    } catch (_) {}
    return null;
  }

  Future<List<RaftReleaseNote>> _load(bool force, String? requireTag) async {
    final s = await _read(), now = _clk(), at = s?.at;
    final fresh =
        at != null &&
        !now.isBefore(at) &&
        now.difference(at) < maxAge &&
        (appBuild == null || s?.b == appBuild);
    final ok =
        requireTag == null || (s?.n.any((n) => n.id == requireTag) ?? false);
    if (s != null && fresh && ok && !force) return s.n;
    try {
      return await _fetch();
    } catch (_) {
      if (s != null && ok) return s.n;
      rethrow;
    }
  }
}

List<RaftReleaseNote> releasesBetween(
  List<RaftReleaseNote> notes, {
  required String offeredTag,
  required String? installedTag,
  required String installedVersion,
}) {
  final o = notes.indexWhere((n) => n.id == offeredTag);
  if (o < 0) return const [];
  final ins = installedTag == null || installedTag.isEmpty
      ? -1
      : notes.indexWhere((n) => n.id == installedTag);
  final end = ins > o ? ins : (ins >= 0 ? o + 1 : notes.length);
  return [
    for (var i = o; i < end; i++)
      if (!notes[i].retracted &&
          (i == o ||
              ins > o ||
              _cmp(notes[i].version ?? '', installedVersion) > 0))
        notes[i],
  ];
}

List<int> _core(String v) => [
  for (final p in v.split('-').first.split('.')) int.tryParse(p) ?? 0,
];

int _cmp(String a, String b) {
  final x = _core(a), y = _core(b);
  for (var i = 0; i < 3; i++) {
    final c = (i < x.length ? x[i] : 0).compareTo(i < y.length ? y[i] : 0);
    if (c != 0) return c;
  }
  return 0;
}

List<RaftReleaseNote> markInstalled(
  List<RaftReleaseNote> notes, {
  required String? installedTag,
  required String installedVersion,
}) {
  var at = installedTag == null || installedTag.isEmpty
      ? -1
      : notes.indexWhere((n) => n.id == installedTag);
  if (at < 0) {
    final same = [
      for (final (i, n) in notes.indexed)
        if (!n.retracted && n.version == installedVersion) i,
    ];
    if (same.length == 1) at = same.single;
  }
  if (at < 0) return notes;
  return [
    for (final (i, n) in notes.indexed)
      RaftReleaseNote(
        id: n.id,
        date: n.date,
        version: n.version,
        current: i == at,
        isNew: i < at && !n.retracted,
        retracted: n.retracted,
        entries: n.entries,
      ),
  ];
}

enum UpdateNotesStatus { loading, ready, empty, failed }

class UpdateReleaseNotes extends ChangeNotifier {
  UpdateReleaseNotes(this.source);
  final ClientReleaseNotes source;

  UpdateNotesStatus status = UpdateNotesStatus.loading;
  List<RaftReleaseNote> releases = const [];
  String? _tag, _insTag;
  String _insVer = '';
  int _tk = 0;
  // ignore: raft_lints/avoid_imperative_notice_state -- lifecycle flag.
  bool _dead = false;

  void show(
    AppRelease release, {
    required String installedTag,
    required String installedVersion,
  }) {
    if (_tag == release.releaseTag) return;
    _tag = release.releaseTag;
    _insTag = installedTag;
    _insVer = installedVersion;
    _start();
  }

  void retry() {
    if (_tag == null) return;
    _start();
    notifyListeners();
  }

  void _start() {
    final tk = ++_tk, tag = _tag!;
    status = UpdateNotesStatus.loading;
    releases = const [];
    source
        .load(requireTag: tag)
        .then(
          (notes) {
            if (_dead || tk != _tk) return;
            releases = releasesBetween(
              notes,
              offeredTag: tag,
              installedTag: _insTag,
              installedVersion: _insVer,
            );
            status = releases.isEmpty
                ? UpdateNotesStatus.empty
                : UpdateNotesStatus.ready;
            notifyListeners();
          },
          onError: (Object _) {
            if (_dead || tk != _tk) return;
            status = UpdateNotesStatus.failed;
            notifyListeners();
          },
        );
  }

  @override
  void dispose() {
    _dead = true;
    super.dispose();
  }
}

const _kinds = {
  'feature': RaftReleaseNoteKind.feature,
  'improvement': RaftReleaseNoteKind.improvement,
  'fix': RaftReleaseNoteKind.fix,
  'breaking': RaftReleaseNoteKind.breaking,
  'deprecated': RaftReleaseNoteKind.deprecated,
};
final _isoDate = RegExp(r'^\d{4}-\d{2}-\d{2}$');

@visibleForTesting
List<RaftReleaseNote> parseClientReleaseNotes(String body) {
  final Object? raw;
  try {
    raw = jsonDecode(body);
  } on FormatException {
    throw const FormatException('release notes');
  }
  if (raw is! Map || raw['items'] is! List) {
    throw const FormatException('release notes page');
  }
  var cur = true;
  return [
    for (final item in raw['items'] as List)
      _parseRelease(item, () {
        final c = cur;
        cur = false;
        return c;
      }),
  ];
}

RaftReleaseNote _parseRelease(Object? raw, bool Function() takeCur) {
  if (raw is! Map) throw const FormatException('release');
  final id = raw['releaseId'], d = raw['date'], st = raw['state'];
  final v = raw['version'], es = raw['entries'];
  if (id is! String ||
      id.isEmpty ||
      d is! String ||
      !_isoDate.hasMatch(d) ||
      (st != 'published' && st != 'retracted') ||
      (v != null && v is! String) ||
      es is! List) {
    throw const FormatException('release');
  }
  return RaftReleaseNote(
    id: id,
    date: d,
    version: v as String?,
    current: st == 'published' && takeCur(),
    retracted: st == 'retracted',
    entries: [
      for (final e in es)
        if (e is Map &&
            _kinds[e['type']] != null &&
            e['text'] is String &&
            e['emphasis'] is bool)
          RaftReleaseNoteEntry(
            _kinds[e['type']]!,
            e['text'] as String,
            emphasis: e['emphasis'] as bool,
          )
        else
          throw const FormatException('release entry'),
    ],
  );
}
