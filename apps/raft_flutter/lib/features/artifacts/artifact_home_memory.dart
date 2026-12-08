// What the Artifacts home keeps on the device across launches, per account
// and server (Web v1.45):
// - its filters (artifactDashboardFilters.ts, `raft:artifacts:filters:v1:`):
//   the place, the author, the status, the search and Relevant to me, at most
//   16 servers per reader, the stored entry removed once back to defaults;
// - the servers seen with Settled (useArtifactHomeGroups.ts,
//   `raft:artifacts:settled-seen:v1:`), at most 16 per reader, the latest
//   last, so a filter that loads no rows keeps the status picker.
// Web's localStorage is its origin's; here the key carries the origin too.
import 'dart:convert';
import 'dart:math' show max;

import '../../data/device_preferences.dart';
import 'artifact_dashboard_data.dart';
import 'artifact_home_groups.dart';

const _filtersPrefix = 'raft:artifacts:filters:v1:';
const _settledPrefix = 'raft:artifacts:settled-seen:v1:';
const _mostServers = 16;

/// `WEB_SEARCH_QUERY_MAX_CHARS`.
const _searchMax = 200;

String? _reader(String origin, String? readerId) =>
    readerId == null || readerId.isEmpty
    ? null
    : jsonEncode([origin, readerId]);

/// The home's filters on one server (Web `ArtifactDashboardFilters`).
class ArtifactHomeFilters {
  const ArtifactHomeFilters({
    this.place,
    this.author,
    this.status = ArtifactHomeStatus.unsettled,
    this.search = '',
    this.relevant = false,
  });

  final ArtifactDashboardPlace? place, author;
  final ArtifactHomeStatus status;
  final String search;
  final bool relevant;

  bool get isDefault =>
      place == null &&
      author == null &&
      status == ArtifactHomeStatus.unsettled &&
      search.isEmpty &&
      relevant == false;

  static String? _key(String origin, String? readerId, String? serverId) {
    final reader = _reader(origin, readerId);
    return reader == null || serverId == null || serverId.isEmpty
        ? null
        : '$_filtersPrefix$reader:$serverId';
  }

  /// What was kept for [serverId]; the defaults where nothing (readable) was.
  static ArtifactHomeFilters read(
    String origin,
    String? readerId,
    String? serverId,
  ) {
    final key = _key(origin, readerId, serverId);
    final raw = key == null ? null : DevicePreferences.current?.getString(key);
    if (raw == null) return const ArtifactHomeFilters();
    try {
      final data = jsonDecode(raw);
      if (data is! Map || data['v'] != 1) return const ArtifactHomeFilters();
      final search = data['search'];
      return ArtifactHomeFilters(
        place: _place(data['place']),
        author: _place(data['author']),
        status: ArtifactHomeStatus.values.firstWhere(
          (status) => status.name == data['status'],
          orElse: () => ArtifactHomeStatus.unsettled,
        ),
        search: search is String ? _clamp(search) : '',
        relevant: data['relevant'] == true,
      );
    } on FormatException {
      return const ArtifactHomeFilters();
    }
  }

  /// Keeps these for [serverId] (removes the entry when they are the
  /// defaults), and forgets the reader's least recent servers past 16.
  void write(String origin, String? readerId, String? serverId) {
    final preferences = DevicePreferences.current;
    final key = _key(origin, readerId, serverId);
    if (preferences == null || key == null) return;
    if (isDefault) {
      preferences.remove(key).ignore();
      return;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    preferences
        .setString(
          key,
          jsonEncode({
            'v': 1,
            'at': now,
            'place': ?_placeJson(place),
            'author': ?_placeJson(author),
            'status': status.name,
            'search': _clamp(search),
            'relevant': relevant,
          }),
        )
        .ignore();
    final prefix = '$_filtersPrefix${_reader(origin, readerId)}:';
    final kept =
        [
            for (final other in preferences.getKeys())
              if (other.startsWith(prefix))
                (key: other, at: other == key ? now : _storedAt(other)),
          ]
          // Web `pruneStoredServers`: oldest first; at the same time the one just
          // written last, so it is never the one forgotten.
          ..sort((a, b) {
            final at = a.at.compareTo(b.at);
            if (at != 0) return at;
            final current = (a.key == key ? 1 : 0) - (b.key == key ? 1 : 0);
            return current != 0 ? current : a.key.compareTo(b.key);
          });
    for (final old in kept.take(max(0, kept.length - _mostServers))) {
      preferences.remove(old.key).ignore();
    }
  }

  static int _storedAt(String key) {
    try {
      final data = jsonDecode(DevicePreferences.current?.getString(key) ?? '');
      return data is Map && data['at'] is int ? data['at'] as int : 0;
    } on FormatException {
      return 0;
    }
  }

  static String _clamp(String search) {
    final runes = search.trim().runes;
    return runes.length > _searchMax
        ? String.fromCharCodes(runes.take(_searchMax))
        : search;
  }

  static Map<String, Object?>? _placeJson(ArtifactDashboardPlace? place) =>
      place == null
      ? null
      : {'id': place.id, 'label': place.label, 'home': place.home};

  static ArtifactDashboardPlace? _place(Object? json) => switch (json) {
    {
      'id': final String id,
      'label': final String label,
      'home': final bool home,
    }
        when id.isNotEmpty =>
      (id: id, label: label, home: home),
    _ => null,
  };
}

/// Web `settled-seen`: the servers whose rows last said Settled, for one
/// reader.
abstract final class ArtifactSettledSeen {
  static String? _key(String origin, String? readerId) {
    final reader = _reader(origin, readerId);
    return reader == null ? null : '$_settledPrefix$reader';
  }

  static List<String> _servers(String? key) {
    final raw = key == null ? null : DevicePreferences.current?.getString(key);
    if (raw == null) return [];
    try {
      final data = jsonDecode(raw);
      if (data is! List) return [];
      final servers = <String>[];
      for (final entry in data) {
        if (entry is String && entry.trim().isNotEmpty && entry.length <= 200) {
          servers
            ..remove(entry)
            ..add(entry);
        }
      }
      return servers.length > _mostServers
          ? servers.sublist(servers.length - _mostServers)
          : servers;
    } on FormatException {
      return [];
    }
  }

  /// Whether [serverId]'s rows said Settled when last read.
  static bool read(String origin, String? readerId, String? serverId) =>
      serverId != null && _servers(_key(origin, readerId)).contains(serverId);

  /// Rows of [serverId] were read: [detected] says whether they said
  /// Settled. Only rows tell: an empty answer leaves what was known.
  static void observe(
    String origin,
    String? readerId,
    String? serverId, {
    required bool detected,
  }) {
    final key = _key(origin, readerId);
    final preferences = DevicePreferences.current;
    if (key == null || serverId == null || preferences == null) return;
    final servers = _servers(key);
    if (detected) {
      if (servers.isNotEmpty && servers.last == serverId) return;
      servers
        ..remove(serverId)
        ..add(serverId);
      while (servers.length > _mostServers) {
        servers.removeAt(0);
      }
    } else if (!servers.remove(serverId)) {
      return;
    }
    (servers.isEmpty
            ? preferences.remove(key)
            : preferences.setString(key, jsonEncode(servers)))
        .ignore();
  }
}
