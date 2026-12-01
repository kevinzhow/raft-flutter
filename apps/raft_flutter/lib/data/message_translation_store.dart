import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show WidgetsBinding;
import 'package:raft_client/raft_client.dart';

import 'cause_notice.dart';
import 'user_error.dart';
import 'workspace_cache.dart';

const messageTranslationLanguages = <String, String>{
  'en': 'English',
  'zh-cn': 'Simplified Chinese',
  'zh-tw': 'Traditional Chinese',
  'ja': 'Japanese',
  'ko': 'Korean',
  'es': 'Spanish',
  'fr': 'French',
  'de': 'German',
  'pt-br': 'Portuguese (Brazil)',
  'it': 'Italian',
  'ru': 'Russian',
};

const followDisplayLanguageTarget = 'display';

String? normalizeTranslationLanguage(String? language) {
  final normalized = language?.trim().toLowerCase();
  if (normalized == null || normalized.isEmpty) return null;
  const aliases = {'zh': 'zh-cn', 'zh-hans': 'zh-cn', 'zh-hant': 'zh-tw'};
  if (aliases[normalized] case final alias?) return alias;
  if (messageTranslationLanguages.containsKey(normalized)) return normalized;
  final base = normalized.split('-').first;
  return messageTranslationLanguages.containsKey(base) ? base : null;
}

enum MessageTranslationMode { auto, manual, off }

enum MessageTranslationDisplay { translated, original, bilingual }

enum MessageTranslationStatus { pending, translated, skipped, failed, notFound }

@immutable
class MessageTranslationEntry {
  const MessageTranslationEntry({
    required this.messageId,
    required this.status,
    this.reason,
    this.translatedContent,
    this.sourceLanguage,
    this.targetLanguage,
    this.originalContent,
    this.pendingBatch,
    this.showOriginal,
  });
  final String messageId;
  final MessageTranslationStatus status;
  final String? reason, translatedContent, sourceLanguage, targetLanguage;
  final String? originalContent;

  final int? pendingBatch;
  final bool? showOriginal;

  bool get hasContent =>
      status == MessageTranslationStatus.translated &&
      (translatedContent?.trim().isNotEmpty ?? false);

  bool get indicated =>
      hasContent ||
      status == MessageTranslationStatus.pending ||
      status == MessageTranslationStatus.failed;

  MessageTranslationEntry withShowOriginal(bool? value) =>
      MessageTranslationEntry(
        messageId: messageId,
        status: status,
        reason: reason,
        translatedContent: translatedContent,
        sourceLanguage: sourceLanguage,
        targetLanguage: targetLanguage,
        originalContent: originalContent,
        pendingBatch: pendingBatch,
        showOriginal: value,
      );

  MessageTranslationEntry timedOut() => MessageTranslationEntry(
    messageId: messageId,
    status: MessageTranslationStatus.failed,
    reason: 'provider_timeout',
    targetLanguage: targetLanguage,
    originalContent: originalContent,
    showOriginal: showOriginal,
  );
}

/// server's gate (`/servers/:id/translation-settings`).
@immutable
class MessageTranslationSettings {
  const MessageTranslationSettings({
    required this.preferredLanguage,
    required this.effectiveLanguage,
    required this.mode,
    required this.display,
    required this.serverEnabled,
    required this.providerAvailable,
    required this.canManage,
    required this.loaded,
  });
  final String? preferredLanguage;
  final String effectiveLanguage;
  final MessageTranslationMode mode;
  final MessageTranslationDisplay display;
  final bool serverEnabled, providerAvailable, canManage;

  final bool loaded;
  bool get available => loaded && serverEnabled && providerAvailable;

  String? get targetLanguage => available && mode != MessageTranslationMode.off
      ? effectiveLanguage
      : null;
}

@immutable
class MessageTranslationPresentation {
  const MessageTranslationPresentation({
    this.entry,
    this.eligible = false,
    this.skeleton = false,
    this.needsRequest = false,
    this.manualAction = false,
    this.showingOriginal = false,
    this.translatedContent,
    this.bilingual = false,
  });
  static const none = MessageTranslationPresentation();

  final MessageTranslationEntry? entry;
  final bool eligible;

  final bool skeleton;

  final bool needsRequest;

  final bool manualAction;
  final bool showingOriginal;
  final String? translatedContent;

  final bool bilingual;
  bool get manualPending => entry?.status == MessageTranslationStatus.pending;
  bool get indicated => entry?.indicated ?? false;
}

@immutable
class PublicTranslationScope {
  const PublicTranslationScope({
    required this.serverId,
    required this.slug,
    required this.enabled,
    required this.available,
    this.preferences,
  });
  final String serverId, slug;
  final bool enabled, available;

  final Map<String, dynamic> Function()? preferences;

  PublicTranslationScope withAvailable(bool value) => PublicTranslationScope(
    serverId: serverId,
    slug: slug,
    enabled: enabled,
    available: value,
    preferences: preferences,
  );
}

class _ServerGate {
  const _ServerGate({
    required this.enabled,
    required this.available,
    required this.canManage,
  });
  final bool enabled, available, canManage;
}

abstract interface class MessageTranslationAuthority {
  RaftClient get client;
  RaftRecord? get server;
  WorkspaceCache? get cache;
  Future<List<Map<String, dynamic>>> readDeviceTranslations(String serverId);
  void writeDeviceTranslations(
    String serverId,
    List<Map<String, dynamic>> entries,
  );
  Future<dynamic> readTranslationGate(String serverId);
  void saveTranslationGate(String serverId, Map<String, dynamic>? gate);
}

/// batched `/message-translations:batch` requests. Like Web the cache
class MessageTranslationStore extends ChangeNotifier {
  MessageTranslationStore(this.w) {
    _followers.add(this);
    _events = w.client.events.listen((event) {
      if (event.name == 'account:updated') {
        _adopt();
        notifyListeners();
      }
    });
  }

  @visibleForTesting
  static List<String> Function() deviceLanguages = () => [
    for (final locale in WidgetsBinding.instance.platformDispatcher.locales)
      locale.toLanguageTag(),
  ];

  static String get displayLanguageTarget =>
      _followed ??
      (deviceLanguages().firstOrNull?.toLowerCase().startsWith('zh') == true
          ? 'zh-cn'
          : 'en');
  static String? _followed;

  static final _followers = <MessageTranslationStore>{};

  static void followDisplayLanguage(String locale) {
    final next = normalizeTranslationLanguage(locale) ?? 'en';
    final changed = displayLanguageTarget != next;
    _followed = next;
    if (changed) {
      for (final store in [..._followers]) {
        store._displayLanguageChanged();
      }
    }
  }

  void _displayLanguageChanged() {
    if (_disposed) return;
    _memo = null;
    notifyListeners();
  }

  static const pendingTimeout = Duration(milliseconds: 30250);

  static const batchDelay = Duration(milliseconds: 120);
  static const maxBatch = 200;

  static const persistDelay = Duration(milliseconds: 800);

  static const _stableSkips = {
    'same_language',
    'system_message',
    'code_or_link_only',
    'low_confidence',
    'content_invalid',
  };

  final MessageTranslationAuthority w;
  StreamSubscription<RaftEvent>? _events;
  Object? _identity;
  int _epoch = 0, _batch = 0;
  final _entries = <String, MessageTranslationEntry>{};
  final _servers = <String, _ServerGate>{};
  final _loading = <String>{}, _failedLoads = <String>{};
  final _inFlight = <String>{};
  final _timeouts = <int, Timer>{};
  final _queued = <String, RaftMessage>{};
  Timer? _flush;

  final _settingsErrors = CauseNotices<String>();
  String? get settingsError {
    _adopt();
    final id = _serverId;
    return id == null ? null : _settingsErrors.messageFor(id);
  }

  static String _settingsLoadFailed(Object failure) => userErrorText(
    failure,
    fallback: 'Failed to load translation settings',
    where: 'translation settings',
  );

  final _verified = <String>{};

  final _restored = <String>{};

  final _homes = <String, (String, String)>{};

  final _fromDevice = <String>{};

  final _dirty = <String>{};
  final _revokedChannelSeq = <(String, String), int>{};
  int _revocationTick = 0;
  Timer? _persist;

  void _adopt() {
    final next = (w.client.origin, w.client.user?.id);
    if (_identity == next) return;
    _identity = next;
    _epoch++;
    _memo = null;
    _entries.clear();
    _servers.clear();
    _loading.clear();
    _failedLoads.clear();
    _inFlight.clear();
    _queued.clear();
    _flush?.cancel();
    _verified.clear();
    _restored.clear();
    _homes.clear();
    _fromDevice.clear();
    _dirty.clear();
    _revokedChannelSeq.clear();
    _persist?.cancel();
    _persist = null;
    for (final timer in _timeouts.values) {
      timer.cancel();
    }
    _timeouts.clear();
    _settingsErrors.clearAll();
  }

  void revokeChannel(String serverId, String channelId) {
    _revokedChannelSeq[(serverId, channelId)] = ++_revocationTick;
    final ids = [
      for (final entry in _homes.entries)
        if (entry.value.$1 == serverId && entry.value.$2 == channelId)
          entry.key,
    ];
    for (final id in ids) {
      _entries.remove(id);
      _homes.remove(id);
      _dirty.remove(id);
      _fromDevice.remove(id);
    }
    if (_public == null && _serverId == serverId) {
      _queued.removeWhere((_, message) => message.channelId == channelId);
    }
    if (ids.isNotEmpty) notifyListeners();
  }

  void revokeServer(String serverId) {
    final ids = [
      for (final entry in _homes.entries)
        if (entry.value.$1 == serverId) entry.key,
    ];
    for (final id in ids) {
      _entries.remove(id);
      _homes.remove(id);
      _dirty.remove(id);
      _fromDevice.remove(id);
    }
    _servers.remove(serverId);
    _verified.remove(serverId);
    _restored.remove(serverId);
    _loading.remove(serverId);
    _failedLoads.remove(serverId);
    _settingsErrors.clear(serverId);
    if (_public == null && _serverId == serverId) {
      _queued.clear();
    }
    if (ids.isNotEmpty) notifyListeners();
  }

  PublicTranslationScope? _public;
  _ServerGate? _publicGate;

  void usePublicServer(PublicTranslationScope scope) {
    _adopt();
    final same =
        _public != null &&
        _public!.serverId == scope.serverId &&
        _public!.slug == scope.slug &&
        _public!.enabled == scope.enabled &&
        _public!.available == scope.available &&
        _public!.preferences == scope.preferences;
    if (same) return;
    _public = scope;
    _publicGate = _ServerGate(
      enabled: scope.enabled,
      available: scope.available,
      canManage: false,
    );
    _memo = null;
    notifyListeners();
  }

  void clearPublicServer() {
    if (_public == null) return;
    _public = null;
    _publicGate = null;
    _memo = null;
  }

  void publicPreferencesChanged() {
    _memo = null;
    notifyListeners();
  }

  String? get _serverId => _public?.serverId ?? w.server?.id;
  bool get settingsLoading => _public == null && _loading.contains(_serverId);

  MessageTranslationSettings? _memo;
  Object? _memoUser, _memoGate;

  MessageTranslationSettings get settings {
    _adopt();
    final user =
        _public?.preferences?.call() ?? w.client.user?.json ?? const {};
    final gate = _public != null ? _publicGate : _servers[_serverId];
    final memo = _memo;
    if (memo != null &&
        identical(user, _memoUser) &&
        identical(gate, _memoGate)) {
      return memo;
    }
    _memoUser = user;
    _memoGate = gate;
    return _memo = _settings(user, gate);
  }

  MessageTranslationSettings _settings(Map user, _ServerGate? gate) {
    final preferred = normalizeTranslationLanguage(
      (user['preferredLanguage'] ?? user['targetLanguage'])?.toString(),
    );
    final mode = switch (user['preferredTranslationMode'] ??
        user['translationMode']) {
      'auto' => MessageTranslationMode.auto,
      'manual' => MessageTranslationMode.manual,
      'off' => MessageTranslationMode.off,
      _ => switch (user['autoTranslationEnabled']) {
        false => MessageTranslationMode.off,
        _ => MessageTranslationMode.auto,
      },
    };
    return MessageTranslationSettings(
      preferredLanguage: preferred,
      effectiveLanguage: preferred ?? displayLanguageTarget,
      mode: mode,
      display: switch (user['preferredTranslationDisplay']) {
        'bilingual' => MessageTranslationDisplay.bilingual,
        'original' => MessageTranslationDisplay.original,
        _ => MessageTranslationDisplay.translated,
      },
      serverEnabled: gate?.enabled ?? false,
      providerAvailable: gate?.available ?? false,
      canManage: gate?.canManage ?? false,
      loaded: gate != null,
    );
  }

  void ensureSettings({bool force = false}) {
    _adopt();
    final id = _serverId;
    if (_public != null) return;
    if (_disposed || id == null || _loading.contains(id)) return;
    if (!force && (_verified.contains(id) || _failedLoads.contains(id))) {
      return;
    }
    _loading.add(id);
    _failedLoads.remove(id);
    _settingsErrors.clear(id);
    final epoch = _epoch, generation = w.client.generation;
    if (force) notifyListeners();
    unawaited(() async {
      try {
        final data = await w.client.get('/servers/$id/translation-settings');
        if (epoch != _epoch) return;
        _acceptGate(id, _gate(data));
      } on RaftApiException catch (e) {
        if (epoch != _epoch) return;
        if (e.status == 404 || e.status == 501) {
          _acceptGate(
            id,
            _ServerGate(enabled: false, available: false, canManage: false),
          );
        } else if (generation == w.client.generation) {
          _failedLoads.add(id);
          _settingsErrors.raise(id, _settingsLoadFailed(e));
        }
      } catch (e) {
        if (epoch != _epoch) return;
        if (generation == w.client.generation) {
          _failedLoads.add(id);
          _settingsErrors.raise(id, _settingsLoadFailed(e));
        }
      } finally {
        if (epoch == _epoch) {
          _loading.remove(id);
          notifyListeners();
        }
      }
    }());
  }

  void _acceptGate(String id, _ServerGate gate) {
    _servers[id] = gate;
    _verified.add(id);
    final role = w.server?.id == id ? w.server?.string('role') : null;
    if (role == null) return;
    w.saveTranslationGate(id, {
      'translationEnabled': gate.enabled,
      'translationAvailable': gate.available,
      'canManageTranslation': gate.canManage,
      'role': role,
    });
  }

  _ServerGate _gate(Object? data) {
    final map = data is Map ? data : const {};
    return _ServerGate(
      enabled: map['translationEnabled'] == true,
      available:
          (map['translationAvailable'] ?? map['available'] ?? true) == true,
      canManage: map['canManageTranslation'] == true,
    );
  }

  void adoptServerSettings(Object? response) {
    _adopt();
    final id = _serverId;
    if (id == null || response is! Map) return;
    _acceptGate(id, _gate(response));
    notifyListeners();
  }

  MessageTranslationPresentation present(RaftMessage message) {
    final s = settings;
    final target = s.targetLanguage;
    if (target == null || !_translatable(message)) {
      return MessageTranslationPresentation.none;
    }
    final own =
        message.string('senderType') == 'user' &&
        w.client.user?.id != null &&
        message.senderId == w.client.user?.id;
    if (s.mode != MessageTranslationMode.manual && own) {
      return MessageTranslationPresentation.none;
    }
    final raw = _entries[message.id];
    final entry =
        raw != null &&
            raw.targetLanguage == target &&
            (raw.originalContent == null ||
                raw.originalContent == message.content)
        ? raw
        : null;
    if (entry != null && _fromDevice.remove(message.id)) _save(message.id);
    final hasContent = entry?.hasContent ?? false;
    final display = switch (entry?.showOriginal) {
      true => MessageTranslationDisplay.original,
      false when s.display == MessageTranslationDisplay.original =>
        MessageTranslationDisplay.translated,
      _ => s.display,
    };
    final showingOriginal = display == MessageTranslationDisplay.original;
    final auto = s.mode == MessageTranslationMode.auto;
    final translated = hasContent && !showingOriginal
        ? entry!.translatedContent
        : null;
    return MessageTranslationPresentation(
      entry: entry,
      eligible: true,
      skeleton:
          auto &&
          !showingOriginal &&
          (entry == null || entry.status == MessageTranslationStatus.pending),
      needsRequest: auto && entry == null,
      manualAction:
          s.mode == MessageTranslationMode.manual &&
          message.content.trim().isNotEmpty &&
          !hasContent &&
          entry?.status != MessageTranslationStatus.failed,
      showingOriginal: showingOriginal,
      translatedContent: translated,
      bilingual:
          translated != null &&
          display == MessageTranslationDisplay.bilingual &&
          message.content.isNotEmpty,
    );
  }

  bool _translatable(RaftMessage message) {
    if (message.string('messageType') == 'system') return false;
    if (message.json['pendingSend'] == true) return false;
    final metadata = message.json['actionMetadata'];
    return metadata is! Map ||
        !const {'action-card', 'forwarded-bundle'}.contains(metadata['kind']);
  }

  void want(RaftMessage message) {
    if (_disposed || _queued.containsKey(message.id)) return;
    _queued[message.id] = message;
    _flush ??= Timer(batchDelay, _flushQueued);
  }

  void _flushQueued() {
    _flush = null;
    if (_queued.isEmpty) return;
    final batch = _queued.values.toList();
    _queued.clear();
    if (settings.mode != MessageTranslationMode.auto) return;
    unawaited(requestTranslations(batch));
  }

  Future<void> translate(RaftMessage message) =>
      requestTranslations([message], force: true);

  void setShowOriginal(String messageId, bool showOriginal) {
    final entry = _entries[messageId];
    if (entry == null) return;
    _entries[messageId] = entry.withShowOriginal(showOriginal);
    _save(messageId);
    notifyListeners();
  }

  Future<void> requestTranslations(
    List<RaftMessage> messages, {
    bool force = false,
  }) async {
    final target = settings.targetLanguage;
    if (target == null) return;
    final viewer = w.client.user?.id;
    final candidates = <RaftMessage>[];
    final seen = <String>{};
    for (final message in messages) {
      if (!seen.add(message.id) || !_translatable(message)) continue;
      if (!force &&
          message.string('senderType') == 'user' &&
          viewer != null &&
          message.senderId == viewer) {
        continue;
      }
      final existing = _entries[message.id];
      final request =
          existing == null ||
          (existing.originalContent != null &&
              existing.originalContent != message.content) ||
          existing.targetLanguage != target ||
          (existing.status != MessageTranslationStatus.pending && force);
      if (request) candidates.add(message);
    }
    if (candidates.isEmpty) return;
    final batch = candidates.take(maxBatch).toList();
    final ids = [for (final m in batch) m.id];
    final key =
        '$target:${([...ids]..sort()).join(',')}:${force ? 'force' : 'normal'}';
    if (_disposed || !_inFlight.add(key)) return;
    final serial = ++_batch, epoch = _epoch;
    final generation = w.client.generation;
    final original = {for (final m in batch) m.id: m.content};
    final requestPublic = _public;
    final requestServerId = _serverId;
    final server = requestPublic == null ? requestServerId : null;
    for (final m in batch) {
      if (server != null) _homes[m.id] = (server, m.channelId);
      _fromDevice.remove(m.id);
      _entries[m.id] = MessageTranslationEntry(
        messageId: m.id,
        status: MessageTranslationStatus.pending,
        targetLanguage: target,
        originalContent: m.content,
        pendingBatch: serial,
        showOriginal: force ? false : null,
      );
    }
    _timeouts[serial] = Timer(pendingTimeout, () => _timeout(serial, ids));
    notifyListeners();
    if (candidates.length > batch.length) {
      for (final m in candidates.skip(maxBatch)) {
        want(m);
      }
    }
    try {
      final scope = requestPublic;
      final data = await w.client.post(
        scope == null
            ? '/message-translations:batch'
            : '/public/servers/${Uri.encodeComponent(scope.slug)}/message-translations:batch',
        data: {
          'messageIds': ids,
          'targetLanguage': target,
          'mode': force ? 'manual' : 'auto',
        },
      );
      if (epoch != _epoch) return;
      final map = data is Map ? data : const {};
      final raw =
          (map['results'] ?? map['translations'] ?? map['items'] ?? [])
              as Object?;
      final results = raw is List ? raw.whereType<Map>() : const <Map>[];
      final answered = <String>{};
      for (final result in results) {
        if (result['messageId'] == null) continue;
        final id = '${result['messageId']}';
        answered.add(id);
        final previous = _entries[id];
        if (previous?.pendingBatch != serial) continue;
        final entry = _entry(result, original[id], previous?.showOriginal);
        _entries[id] = entry.status == MessageTranslationStatus.pending
            ? MessageTranslationEntry(
                messageId: id,
                status: entry.status,
                reason: entry.reason,
                targetLanguage: entry.targetLanguage,
                originalContent: entry.originalContent,
                pendingBatch: previous?.pendingBatch ?? serial,
              )
            : entry;
        _save(id);
      }
      for (final id in ids) {
        if (answered.contains(id)) continue;
        if (_entries[id]?.pendingBatch != serial) continue;
        _entries[id] = MessageTranslationEntry(
          messageId: id,
          status: MessageTranslationStatus.notFound,
          reason: 'not_found',
          targetLanguage: target,
          originalContent: original[id],
        );
      }
    } on RaftApiException catch (e) {
      if (epoch != _epoch) return;
      _fail(
        ids,
        original,
        target,
        serial,
        generation,
        requestServerId,
        requestPublic,
        unavailable: e.status,
      );
    } catch (_) {
      if (epoch != _epoch) return;
      _fail(
        ids,
        original,
        target,
        serial,
        generation,
        requestServerId,
        requestPublic,
      );
    } finally {
      if (epoch == _epoch) {
        _inFlight.remove(key);
        if (!ids.any((id) => _entries[id]?.pendingBatch == serial)) {
          _timeouts.remove(serial)?.cancel();
        }
        notifyListeners();
      }
    }
  }

  void _fail(
    List<String> ids,
    Map<String, String> original,
    String target,
    int serial,
    int generation,
    String? requestServerId,
    PublicTranslationScope? requestPublic, {
    int? unavailable,
  }) {
    final sameScope =
        generation == w.client.generation &&
        requestServerId == _serverId &&
        (requestPublic != null) == (_public != null) &&
        (requestPublic == null || requestPublic.slug == _public?.slug);
    if (!sameScope) {
      for (final id in ids) {
        if (_entries[id]?.pendingBatch == serial) _entries.remove(id);
      }
      return;
    }
    if (unavailable == 404 || unavailable == 501) {
      for (final id in ids) {
        if (_entries[id]?.pendingBatch == serial) _entries.remove(id);
      }
      if (requestPublic != null) {
        _public = _public!.withAvailable(false);
        _publicGate = _ServerGate(
          enabled: _public!.enabled,
          available: false,
          canManage: false,
        );
        _memo = null;
      } else if (requestServerId != null) {
        _servers[requestServerId] = _ServerGate(
          enabled: _servers[requestServerId]?.enabled ?? false,
          available: false,
          canManage: _servers[requestServerId]?.canManage ?? false,
        );
        _memo = null;
      }
      return;
    }
    for (final id in ids) {
      if (_entries[id]?.pendingBatch != serial) continue;
      _entries[id] = MessageTranslationEntry(
        messageId: id,
        status: MessageTranslationStatus.failed,
        reason: 'provider',
        targetLanguage: target,
        originalContent: original[id],
      );
    }
  }

  void _timeout(int serial, List<String> ids) {
    _timeouts.remove(serial);
    var changed = false;
    for (final id in ids) {
      final entry = _entries[id];
      if (entry?.status != MessageTranslationStatus.pending ||
          entry?.pendingBatch != serial) {
        continue;
      }
      _entries[id] = entry!.timedOut();
      changed = true;
    }
    if (changed) notifyListeners();
  }

  MessageTranslationEntry _entry(
    Map raw,
    String? originalContent,
    bool? showOriginal,
  ) {
    var reason =
        raw['quotaReason'] ??
        raw['skipReason'] ??
        raw['failureReason'] ??
        raw['reason'];
    if (reason == 'provider_failed') reason = 'provider';
    if (reason == 'placeholder_mismatch') reason = 'placeholder';
    final entry = MessageTranslationEntry(
      messageId: '${raw['messageId']}',
      status: switch (raw['status']) {
        'pending' => MessageTranslationStatus.pending,
        'translated' => MessageTranslationStatus.translated,
        'skipped' => MessageTranslationStatus.skipped,
        'failed' => MessageTranslationStatus.failed,
        _ => MessageTranslationStatus.notFound,
      },
      reason: reason?.toString(),
      translatedContent: (raw['translatedContent'] ?? raw['translation'])
          ?.toString(),
      sourceLanguage: (raw['sourceLanguage'] ?? raw['sourceLang'])?.toString(),
      targetLanguage: (raw['targetLanguage'] ?? raw['targetLang'])?.toString(),
      originalContent: originalContent,
    );
    return showOriginal != null && entry.hasContent
        ? entry.withShowOriginal(showOriginal)
        : entry;
  }

  Future<void> restore() async {
    _adopt();
    final server = _serverId, role = w.server?.string('role');
    if (_disposed || _public != null || server == null || w.cache == null) {
      return;
    }
    if (!_restored.add(server)) return;
    final epoch = _epoch;
    final revocationTick = _revocationTick;
    final (rows, gate) = await (
      w.readDeviceTranslations(server),
      w.readTranslationGate(server),
    ).wait;
    if (_disposed || epoch != _epoch) return;
    if (gate is Map && _servers[server] == null) {
      if (gate['role'] == role && role != null) {
        _servers[server] = _gate(gate);
      } else {
        w.saveTranslationGate(server, null);
      }
    }
    for (final row in rows) {
      final entry = _restoredEntry(row);
      final channel = row['channelId'];
      if (entry == null || channel is! String) continue;
      if ((_revokedChannelSeq[(server, channel)] ?? 0) > revocationTick) {
        continue;
      }
      if (_entries.containsKey(entry.messageId)) continue;
      _entries[entry.messageId] = entry;
      _homes[entry.messageId] = (server, channel);
      _fromDevice.add(entry.messageId);
    }
    notifyListeners();
  }

  static bool _persistable(MessageTranslationEntry entry) =>
      entry.targetLanguage != null &&
      entry.originalContent != null &&
      (entry.hasContent ||
          entry.status == MessageTranslationStatus.skipped &&
              _stableSkips.contains(entry.reason));

  static MessageTranslationEntry? _restoredEntry(Map<String, dynamic> row) {
    final id = row['messageId'], target = row['targetLanguage'];
    final original = row['originalContent'];
    if (id is! String || target is! String || original is! String) {
      return null;
    }
    String? text(String key) => row[key] is String ? row[key] : null;
    final entry = MessageTranslationEntry(
      messageId: id,
      status: switch (row['status']) {
        'translated' => MessageTranslationStatus.translated,
        'skipped' => MessageTranslationStatus.skipped,
        _ => MessageTranslationStatus.notFound,
      },
      reason: text('reason'),
      translatedContent: text('translatedContent'),
      sourceLanguage: text('sourceLanguage'),
      targetLanguage: target,
      originalContent: original,
      showOriginal: row['showOriginal'] is bool ? row['showOriginal'] : null,
    );
    return _persistable(entry) ? entry : null;
  }

  void _save(String id) {
    if (_disposed || w.cache == null || !_homes.containsKey(id)) return;
    final entry = _entries[id];
    if (entry == null || !_persistable(entry)) return;
    _dirty.add(id);
    _persist ??= Timer(persistDelay, flushDevice);
  }

  void flushDevice() {
    _persist?.cancel();
    _persist = null;
    _adopt();
    if (_disposed || _dirty.isEmpty) return;
    final byServer = <String, List<Map<String, dynamic>>>{};
    for (final id in _dirty) {
      final entry = _entries[id], home = _homes[id];
      if (entry == null || home == null || !_persistable(entry)) continue;
      final (server, channel) = home;
      byServer.putIfAbsent(server, () => []).add({
        'messageId': id,
        'channelId': channel,
        'status': entry.status.name,
        'reason': ?entry.reason,
        'translatedContent': ?entry.translatedContent,
        'sourceLanguage': ?entry.sourceLanguage,
        'targetLanguage': entry.targetLanguage,
        'originalContent': entry.originalContent,
        'showOriginal': ?entry.showOriginal,
      });
    }
    _dirty.clear();
    for (final MapEntry(key: server, value: rows) in byServer.entries) {
      w.writeDeviceTranslations(server, rows);
    }
  }

  bool _disposed = false;
  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _followers.remove(this);
    _epoch++;
    _events?.cancel();
    _flush?.cancel();
    _persist?.cancel();
    for (final timer in _timeouts.values) {
      timer.cancel();
    }
    super.dispose();
  }
}
