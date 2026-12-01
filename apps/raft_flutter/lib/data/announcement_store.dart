import 'dart:async';

import 'package:flutter/foundation.dart';

@immutable
class AnnouncementPageData {
  const AnnouncementPageData({this.title, required this.body});
  final String? title;
  final String body;
}

@immutable
class AnnouncementCta {
  const AnnouncementCta({required this.label, required this.href});
  final String label, href;

  bool get internal => href.startsWith('/') || href.startsWith('?');
}

@immutable
class AnnouncementImage {
  const AnnouncementImage({required this.assetId, required this.alt});
  final String assetId, alt;
}

@immutable
class Announcement {
  const Announcement({
    required this.id,
    required this.title,
    required this.pages,
    this.label,
    this.cta,
    this.image,
    this.publishedAt,
    this.startsAt,
    this.endsAt,
    this.locale,
    this.deliveryVersion,
    this.deliveryServerId,
  });

  final String id, title;

  final String? label;
  final AnnouncementCta? cta;
  final AnnouncementImage? image;

  final List<AnnouncementPageData> pages;
  final String? publishedAt, startsAt, endsAt, locale;

  final int? deliveryVersion;

  final String? deliveryServerId;

  static Announcement? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    if (id is! String || id.isEmpty) return null;
    final pages = <AnnouncementPageData>[
      if (raw['pages'] is List)
        for (final page in raw['pages'] as List)
          if (page is Map && page['body'] is String)
            AnnouncementPageData(
              title: page['title'] is String ? page['title'] as String : null,
              body: page['body'] as String,
            ),
    ];
    String? text(String key) => raw[key] is String ? raw[key] as String : null;
    final label = text('label')?.trim();
    final cta = raw['cta'];
    final image = raw['image'];
    final scope = raw['deliveryScope'];
    return Announcement(
      id: id,
      title: text('title') ?? '',
      pages: pages,
      label: label == null || label.isEmpty ? null : label,
      cta:
          cta is Map &&
              cta['label'] is String &&
              (cta['label'] as String).trim().isNotEmpty &&
              cta['href'] is String &&
              (cta['href'] as String).trim().isNotEmpty
          ? AnnouncementCta(
              label: (cta['label'] as String).trim(),
              href: (cta['href'] as String).trim(),
            )
          : null,
      image:
          image is Map && image['assetId'] is String && image['alt'] is String
          ? AnnouncementImage(
              assetId: image['assetId'] as String,
              alt: image['alt'] as String,
            )
          : null,
      publishedAt: text('publishedAt'),
      startsAt: text('startsAt'),
      endsAt: text('endsAt'),
      locale: text('locale'),
      deliveryVersion: raw['deliveryVersion'] is int
          ? raw['deliveryVersion'] as int
          : null,
      deliveryServerId:
          scope is Map &&
              scope['type'] == 'server' &&
              scope['serverId'] is String
          ? scope['serverId'] as String
          : null,
    );
  }
}

typedef AnnouncementGet = Future<dynamic> Function(
  String path, {
  Map<String, dynamic>? query,
});
typedef AnnouncementPost = Future<dynamic> Function(
  String path, {
  Map<String, dynamic>? query,
});

/// * [load] reads `GET /announcements/active` (the server's OLDEST row this
/// * [dismiss] hides the row and records `POST /announcements/:id/dismiss`
class AnnouncementStore extends ChangeNotifier {
  AnnouncementStore({
    required this.get,
    required this.post,
    required this.principal,
    this.serverId,
  }) : _principal = principal();

  final AnnouncementGet get;
  final AnnouncementPost post;

  final String? Function() principal;
  String? _principal;

  final String? Function()? serverId;
  String? _contextKey;
  bool _contextSynced = false;

  final Map<String, List<String>> _failedByContext = {};

  int _accountGeneration = 0;

  List<Announcement> pending = const [];
  bool loaded = false;

  List<String> markedReadIds = const [];

  List<String> writeFailedIds = const [];

  Future<void>? _inFlight;
  int _generation = 0;
  bool _disposed = false;

  Announcement? get current => pending.isEmpty ? null : pending.first;

  void _syncPrincipal() {
    final next = principal();
    if (next == _principal) return;
    _principal = next;
    reset();
  }

  String _context() => serverId?.call() ?? 'account';

  bool get needsReload => !_contextSynced || _contextKey != _context();

  void _syncContext() {
    final next = _context();
    if (_contextSynced && _contextKey == next) return;
    final first = !_contextSynced;
    _contextSynced = true;
    _contextKey = next;
    if (first) return;
    _generation++;
    _inFlight = null;
    pending = [
      for (final a in pending)
        if (a.deliveryServerId == null || a.deliveryServerId == next) a,
    ];
    loaded = false;
    if (!_disposed) notifyListeners();
  }

  Future<void> load() {
    if (_disposed) return Future.value();
    _syncPrincipal();
    _syncContext();
    if (pending.isNotEmpty) return Future.value();
    final inFlight = _inFlight;
    if (inFlight != null) return inFlight;
    final generation = _generation;
    final requestContext = _context();
    final completer = Completer<void>();
    _inFlight = completer.future;
    () async {
      try {
        final skipped = _failedByContext[requestContext] ?? const <String>[];
        final after = skipped.isEmpty ? null : skipped.last;
        final data = await get(
          '/announcements/active',
          query: after == null && requestContext == 'account'
              ? null
              : {
                  'after': ?after,
                  if (requestContext != 'account') 'server_id': requestContext,
                },
        );
        if (_disposed || generation != _generation) return;
        final rows = data is Map && data['announcements'] is List
            ? [
                for (final raw in data['announcements'] as List)
                  ?Announcement.fromJson(raw),
              ]
            : const <Announcement>[];
        loaded = true;
        if (pending.isEmpty) {
          final hidden = {
            ...(_failedByContext[requestContext] ?? const <String>[]),
            ...markedReadIds,
          };
          pending = [
            for (final row in rows)
              if (!hidden.contains(row.id)) row,
          ];
        }
        notifyListeners();
      } catch (error) {
        if (_disposed || generation != _generation) return;
        debugPrint('Failed to load announcements: $error');
        loaded = true;
        notifyListeners();
      } finally {
        if (identical(_inFlight, completer.future)) _inFlight = null;
        completer.complete();
      }
    }();
    return completer.future;
  }

  Future<void> markRead(String id) async {
    if (_disposed || markedReadIds.contains(id)) return;
    final writeContext = _context();
    final accountGeneration = _accountGeneration;
    markedReadIds = [...markedReadIds, id];
    try {
      await post(
        '/announcements/$id/dismiss',
        query: writeContext == 'account' ? null : {'server_id': writeContext},
      );
    } catch (error) {
      if (_disposed || accountGeneration != _accountGeneration) return;
      final failed = _failedByContext[writeContext] ?? const <String>[];
      if (!failed.contains(id)) {
        _failedByContext[writeContext] = [...failed, id];
      }
      debugPrint('Failed to record announcement as read: $error');
      markedReadIds = [
        for (final marked in markedReadIds)
          if (marked != id) marked,
      ];
      if (!writeFailedIds.contains(id)) {
        writeFailedIds = [...writeFailedIds, id];
      }
      notifyListeners();
    }
  }

  void close(String id) {
    if (_disposed || !pending.any((a) => a.id == id)) return;
    pending = [
      for (final a in pending)
        if (a.id != id) a,
    ];
    notifyListeners();
  }

  Future<void> dismiss(String id) {
    close(id);
    return markRead(id);
  }

  void reset() {
    _generation++;
    _accountGeneration++;
    _inFlight = null;
    _failedByContext.clear();
    _contextSynced = false;
    _contextKey = null;
    final changed =
        pending.isNotEmpty ||
        loaded ||
        markedReadIds.isNotEmpty ||
        writeFailedIds.isNotEmpty;
    pending = const [];
    loaded = false;
    markedReadIds = const [];
    writeFailedIds = const [];
    if (changed && !_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}

enum AnnouncementGateState { pending, blocked, ready }

class AnnouncementOnboardingGate extends ChangeNotifier {
  final Map<String, AnnouncementGateState> byServerId = {};
  final Set<String> sawOnboardingServerIds = {};
  final Map<String, int> _attached = {};

  bool _disposed = false;

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  static AnnouncementGateState fromProjection(Map<String, dynamic>? p) {
    if (p == null) return AnnouncementGateState.blocked;
    if (p['phase'] == null) return AnnouncementGateState.ready;
    final post = p['postSetup'] is Map ? p['postSetup'] as Map : const {};
    if (p['phase'] != 'complete' ||
        post['surveyPending'] == true ||
        post['handoffPending'] == true) {
      return AnnouncementGateState.blocked;
    }
    return AnnouncementGateState.ready;
  }

  AnnouncementGateState stateFor(String serverId) =>
      byServerId[serverId] ?? AnnouncementGateState.pending;

  bool suppressed(String? serverId) =>
      serverId == null ||
      stateFor(serverId) != AnnouncementGateState.ready ||
      sawOnboardingServerIds.contains(serverId);

  void setForServer(String serverId, AnnouncementGateState state) {
    final saw =
        state == AnnouncementGateState.blocked &&
        sawOnboardingServerIds.add(serverId);
    if (_disposed || (byServerId[serverId] == state && !saw)) return;
    byServerId[serverId] = state;
    _changed();
  }

  void report(String serverId, Map<String, dynamic>? projection) =>
      setForServer(serverId, fromProjection(projection));

  void clearForServer(String serverId) {
    if (byServerId.remove(serverId) != null) _changed();
  }

  void attach(String serverId) =>
      _attached[serverId] = (_attached[serverId] ?? 0) + 1;

  void detach(String serverId) {
    final count = (_attached[serverId] ?? 1) - 1;
    if (count <= 0) {
      _attached.remove(serverId);
    } else {
      _attached[serverId] = count;
    }
    _changed();
  }

  bool hasGate(String serverId) => (_attached[serverId] ?? 0) > 0;

  void reset() {
    byServerId.clear();
    sawOnboardingServerIds.clear();
    _changed();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
