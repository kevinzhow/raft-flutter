part of 'client.dart';

/// Web v1.63 voiceDictationDictionaryStore.ts. Limits always come from REST.
class VoiceDictionaryLimits {
  VoiceDictionaryLimits.fromJson(Map json)
    : maxEntries = json['maxEntries'] as int,
      maxTermCodePoints = json['maxTermCodePoints'] as int,
      hotwordMaxCodePoints = json['hotwordMaxCodePoints'] as int,
      maxInjectedHot = json['maxInjectedHot'] as int,
      maxInjectedTerms = json['maxInjectedTerms'] as int;
  final int maxEntries, maxTermCodePoints, hotwordMaxCodePoints;
  final int maxInjectedHot, maxInjectedTerms;
}

class VoiceDictionarySettings {
  const VoiceDictionarySettings({
    required this.enabled,
    required this.autoLearnEnabled,
  });
  VoiceDictionarySettings.fromJson(Map json)
    : enabled = json['enabled'] as bool,
      autoLearnEnabled = json['autoLearnEnabled'] as bool;
  final bool enabled, autoLearnEnabled;
}

class VoiceDictionaryEntry {
  VoiceDictionaryEntry.fromJson(Map json)
    : id = json['id'] as String,
      term = json['term'] as String,
      source = json['source'] as String,
      createdAt = json['createdAt'] as String,
      updatedAt = json['updatedAt'] as String;
  final String id, term, source, createdAt, updatedAt;
}

class VoiceDictionary {
  VoiceDictionary.fromJson(Map json)
    : settings = VoiceDictionarySettings.fromJson(json['settings'] as Map),
      limits = VoiceDictionaryLimits.fromJson(json['limits'] as Map),
      entries = List.unmodifiable(
        (json['entries'] as List).map(
          (e) => VoiceDictionaryEntry.fromJson(e as Map),
        ),
      );
  final VoiceDictionarySettings settings;
  final VoiceDictionaryLimits limits;
  final List<VoiceDictionaryEntry> entries;
}

enum VoiceDictionaryInvalidReason {
  empty('empty'),
  tooLong('too_long'),
  controlChars('control_chars'),
  forbiddenChars('forbidden_chars'),
  tooManyWords('too_many_words'),
  notUseful('not_useful');

  const VoiceDictionaryInvalidReason(this.wire);
  final String wire;
}

enum VoiceDictionaryRefusalKind {
  invalidTerm,
  autoLearnDisabled,
  full,
  disabled,
  notFound,
  rateLimited,
  unknown,
}

class VoiceDictionaryRefusal implements Exception {
  const VoiceDictionaryRefusal(this.kind, {this.reason, this.maxEntries});
  final VoiceDictionaryRefusalKind kind;
  final VoiceDictionaryInvalidReason? reason;
  final int? maxEntries;
  static VoiceDictionaryRefusal fromError(Object error) {
    if (error is! RaftApiException)
      return const VoiceDictionaryRefusal(VoiceDictionaryRefusalKind.unknown);
    final details = error.details['details'];
    final code = error.code;
    if (code == 'invalid_term' && details is Map) {
      for (final reason in VoiceDictionaryInvalidReason.values) {
        if (reason.wire == details['reason'])
          return VoiceDictionaryRefusal(
            VoiceDictionaryRefusalKind.invalidTerm,
            reason: reason,
          );
      }
    }
    if (code == 'auto_learn_disabled')
      return const VoiceDictionaryRefusal(
        VoiceDictionaryRefusalKind.autoLearnDisabled,
      );
    if (error.status == 409 ||
        code == 'dictionary_limit_reached' ||
        code == 'dictionary_full') {
      final max = details is Map ? details['maxEntries'] : null;
      return VoiceDictionaryRefusal(
        VoiceDictionaryRefusalKind.full,
        maxEntries: max is num && max.isFinite && max > 0 ? max.floor() : null,
      );
    }
    return VoiceDictionaryRefusal(switch (code) {
      'voice_dictation_dictionary_disabled' =>
        VoiceDictionaryRefusalKind.disabled,
      'dictionary_entry_not_found' => VoiceDictionaryRefusalKind.notFound,
      'dictionary_rate_limited' => VoiceDictionaryRefusalKind.rateLimited,
      _ =>
        error.status == 429
            ? VoiceDictionaryRefusalKind.rateLimited
            : VoiceDictionaryRefusalKind.unknown,
    });
  }
}

extension RaftVoiceDictionary on RaftClient {
  Future<T> _dictionaryRequest<T>(
    String method,
    String suffix,
    T Function(dynamic) parse, {
    Map<String, dynamic>? data,
  }) async {
    try {
      return parse(
        await _request(
          method,
          '/voice/dictation/dictionary$suffix',
          data: data,
          waitOut429: false,
        ),
      );
    } on RaftApiException catch (error) {
      if (error.staleScope) rethrow;
      throw VoiceDictionaryRefusal.fromError(error);
    }
  }

  Future<VoiceDictionary> fetchVoiceDictionary() => _dictionaryRequest(
    'GET',
    '',
    (data) => VoiceDictionary.fromJson(data as Map),
  );
  Future<({VoiceDictionaryEntry entry, bool created})> addVoiceDictionaryTerm(
    String term, {
    bool learned = false,
  }) => _dictionaryRequest(
    'POST',
    '',
    (data) => (
      entry: VoiceDictionaryEntry.fromJson(data['entry'] as Map),
      created: data['created'] as bool,
    ),
    data: {'term': term, 'source': learned ? 'learned' : 'manual'},
  );
  Future<void> deleteVoiceDictionaryTerm(String id) =>
      _dictionaryRequest('DELETE', '/${Uri.encodeComponent(id)}', (_) {});
  Future<int> clearVoiceDictionary() =>
      _dictionaryRequest('DELETE', '', (data) => data['deletedCount'] as int);
  Future<VoiceDictionarySettings> patchVoiceDictionarySettings({
    bool? enabled,
    bool? autoLearnEnabled,
  }) {
    if (enabled == null && autoLearnEnabled == null)
      throw ArgumentError('At least one setting is required');
    return _dictionaryRequest(
      'PATCH',
      '/settings',
      (data) => VoiceDictionarySettings.fromJson(data['settings'] as Map),
      data: {
        if (enabled != null) 'enabled': enabled,
        if (autoLearnEnabled != null) 'autoLearnEnabled': autoLearnEnabled,
      },
    );
  }
}
