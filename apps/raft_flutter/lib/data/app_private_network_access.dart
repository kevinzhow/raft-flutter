// Web v1.71.2 features/apps/appPrivateNetworkAccess.ts and
// useAppPrivateNetworkAccess.ts. No lifecycle or second-factor ownership here.
import 'package:raft_client/raft_client.dart';

import 'user_error.dart' show raftRefusalSentence;

enum AppPrivateNetworkReason { disabled, notServerPrivate }

enum AppPrivateNetworkState { ineligible, noManifest, off, allowed, notInForce }

enum AppPrivateNetworkStaleReason {
  disabled,
  notServerPrivate,
  noManifest,
  originMoved,
}

typedef AppPrivateNetworkPerson = ({String id, String name});

class AppPrivateNetworkGrant {
  AppPrivateNetworkGrant({
    required this.origin,
    required List<String> addressRanges,
    required this.inForce,
    required this.updatedAt,
    required this.updatedBy,
  }) : addressRanges = List.unmodifiable(addressRanges);
  final String origin, updatedAt;
  final List<String> addressRanges;
  final bool inForce;
  final AppPrivateNetworkPerson? updatedBy;
}

class AppPrivateNetworkAccess {
  const AppPrivateNetworkAccess({
    required this.appName,
    required this.ineligibleReason,
    required this.manifestOrigin,
    required this.grant,
  });
  final String appName;
  final AppPrivateNetworkReason? ineligibleReason;
  final String? manifestOrigin;
  final AppPrivateNetworkGrant? grant;

  /// Null is Web's unreadable outcome, including missing required nullable keys.
  static AppPrivateNetworkAccess? parse(Object? value) {
    if (value is! Map || value['app'] is! Map) {
      return null;
    }
    final app = value['app'] as Map;
    if (app['name'] is! String) {
      return null;
    }
    for (final key in ['ineligibleReason', 'manifestOrigin', 'grant']) {
      if (!value.containsKey(key)) {
        return null;
      }
    }
    final reason = value['ineligibleReason'];
    final origin = value['manifestOrigin'];
    if (reason != null && reason is! String) {
      return null;
    }
    if (origin != null && (origin is! String || origin.isEmpty)) {
      return null;
    }
    AppPrivateNetworkGrant? grant;
    final raw = value['grant'];
    if (raw != null) {
      if (raw is! Map ||
          raw['origin'] is! String ||
          (raw['origin'] as String).isEmpty ||
          raw['addressRanges'] is! List ||
          (raw['addressRanges'] as List).any((v) => v is! String) ||
          raw['inForce'] is! bool ||
          raw['updatedAt'] is! String ||
          !raw.containsKey('updatedBy')) {
        return null;
      }
      final by = raw['updatedBy'];
      if (by != null &&
          (by is! Map || by['id'] is! String || by['name'] is! String)) {
        return null;
      }
      grant = AppPrivateNetworkGrant(
        origin: raw['origin'] as String,
        addressRanges: (raw['addressRanges'] as List).cast<String>(),
        inForce: raw['inForce'] as bool,
        updatedAt: raw['updatedAt'] as String,
        updatedBy: by == null
            ? null
            : (id: by['id'] as String, name: by['name'] as String),
      );
    }
    return AppPrivateNetworkAccess(
      appName: app['name'] as String,
      ineligibleReason: reason == null
          ? null
          : reason == 'disabled'
          ? AppPrivateNetworkReason.disabled
          : AppPrivateNetworkReason.notServerPrivate,
      manifestOrigin: origin as String?,
      grant: grant,
    );
  }

  AppPrivateNetworkState get state => grant != null
      ? grant!.inForce
            ? AppPrivateNetworkState.allowed
            : AppPrivateNetworkState.notInForce
      : ineligibleReason != null
      ? AppPrivateNetworkState.ineligible
      : manifestOrigin != null
      ? AppPrivateNetworkState.off
      : AppPrivateNetworkState.noManifest;
  bool get canAllow => ineligibleReason == null && manifestOrigin != null;
  AppPrivateNetworkStaleReason get staleReason => switch (ineligibleReason) {
    AppPrivateNetworkReason.disabled => AppPrivateNetworkStaleReason.disabled,
    AppPrivateNetworkReason.notServerPrivate =>
      AppPrivateNetworkStaleReason.notServerPrivate,
    null =>
      manifestOrigin != null
          ? AppPrivateNetworkStaleReason.originMoved
          : AppPrivateNetworkStaleReason.noManifest,
  };
}

const appPrivateNetworkMaxRanges = 8;

enum AppPrivateNetworkRangeProblem { empty, tooMany, notARange }

class AppPrivateNetworkTypedRanges {
  AppPrivateNetworkTypedRanges({
    List<String> ranges = const [],
    this.problem,
    this.value,
  }) : ranges = List.unmodifiable(ranges);
  final List<String> ranges;
  final AppPrivateNetworkRangeProblem? problem;
  final String? value;
  bool get ok => problem == null;
}

// ECMAScript whitespace, rather than Dart's different Unicode \s set.
final _rangeSeparators = RegExp(
  r'[\u0009-\u000d\u0020\u00a0\u1680\u2000-\u200a\u2028\u2029\u202f\u205f\u3000\ufeff,]+',
);
final _decimal = RegExp(r'^(0|[1-9][0-9]{0,2})$');
final _hex = RegExp(r'^[0-9a-fA-F]{1,4}$');

bool _ipv4(String text) {
  final parts = text.split('.');
  return parts.length == 4 &&
      parts.every((p) => _decimal.hasMatch(p) && int.parse(p) <= 255);
}

int? _groups(String text, {required bool tail}) {
  if (text.isEmpty) {
    return 0;
  }
  final groups = text.split(':');
  var count = 0;
  for (var i = 0; i < groups.length; i++) {
    final group = groups[i];
    if (tail && i == groups.length - 1 && group.contains('.')) {
      if (!_ipv4(group)) {
        return null;
      }
      count += 2;
    } else {
      if (!_hex.hasMatch(group)) {
        return null;
      }
      count++;
    }
  }
  return count;
}

bool _rangeShape(String value) {
  final parts = value.split('/');
  if (parts.length != 2 || !_decimal.hasMatch(parts[1])) {
    return false;
  }
  final address = parts[0];
  final prefix = int.parse(parts[1]);
  if (!address.contains(':')) {
    return prefix <= 32 && _ipv4(address);
  }
  if (prefix > 128) {
    return false;
  }
  final split = address.split('::');
  if (split.length == 1) {
    return _groups(address, tail: true) == 8;
  }
  if (split.length != 2) {
    return false;
  }
  final head = _groups(split[0], tail: false);
  final rest = _groups(split[1], tail: true);
  return head != null && rest != null && head + rest <= 7;
}

/// Shape only. Preserve spelling/order; private-use and host bits are server rules.
AppPrivateNetworkTypedRanges readAppPrivateNetworkTypedRanges(String text) {
  final ranges = text
      .split(_rangeSeparators)
      .where((v) => v.isNotEmpty)
      .toSet()
      .toList();
  if (ranges.isEmpty) {
    return AppPrivateNetworkTypedRanges(
      problem: AppPrivateNetworkRangeProblem.empty,
    );
  }
  if (ranges.length > appPrivateNetworkMaxRanges) {
    return AppPrivateNetworkTypedRanges(
      problem: AppPrivateNetworkRangeProblem.tooMany,
    );
  }
  for (final value in ranges) {
    if (!_rangeShape(value)) {
      return AppPrivateNetworkTypedRanges(
        problem: AppPrivateNetworkRangeProblem.notARange,
        value: value,
      );
    }
  }
  return AppPrivateNetworkTypedRanges(ranges: ranges);
}

String appPrivateNetworkAccessPath(String clientRowId) =>
    '/integrations/clients/${Uri.encodeComponent(clientRowId)}/private-network-access';
Map<String, dynamic> appPrivateNetworkAllowBody(
  String origin,
  List<String> addressRanges,
) => {'origin': origin, 'addressRanges': List<String>.of(addressRanges)};

/// Raw requests intentionally propagate errors (including step-up 403).
/// The lifecycle owner decides when a failed read hides the section.
class AppPrivateNetworkAccessApi {
  const AppPrivateNetworkAccessApi(this.client);
  final RaftClient client;
  Future<AppPrivateNetworkAccess?> read(String id) async =>
      AppPrivateNetworkAccess.parse(
        await client.get(appPrivateNetworkAccessPath(id)),
      );
  Future<AppPrivateNetworkAccess?> allow(
    String id,
    String origin,
    List<String> ranges,
  ) async => AppPrivateNetworkAccess.parse(
    await client.request(
      'PUT',
      appPrivateNetworkAccessPath(id),
      data: appPrivateNetworkAllowBody(origin, ranges),
    ),
  );
  Future<AppPrivateNetworkAccess?> remove(String id) async =>
      AppPrivateNetworkAccess.parse(
        await client.delete(appPrivateNetworkAccessPath(id)),
      );
}

enum AppPrivateNetworkFailure { rangesRefused, reload, hidden, other }

AppPrivateNetworkFailure appPrivateNetworkFailure(Object error) =>
    switch (error) {
      RaftApiException(status: 400) => AppPrivateNetworkFailure.rangesRefused,
      RaftApiException(status: 409) => AppPrivateNetworkFailure.reload,
      RaftApiException(status: 403 || 404) => AppPrivateNetworkFailure.hidden,
      _ => AppPrivateNetworkFailure.other,
    };
String? appPrivateNetworkRefusal(Object error) =>
    appPrivateNetworkFailure(error) == AppPrivateNetworkFailure.rangesRefused
    ? raftRefusalSentence(error)
    : null;

/// Call only after a 409 reload; null means Web's `gone` outcome.
String? appPrivateNetworkChangedOrigin(
  AppPrivateNetworkAccess? reloaded,
  String sentOrigin,
) =>
    reloaded != null &&
        reloaded.canAllow &&
        reloaded.manifestOrigin != sentOrigin
    ? reloaded.manifestOrigin
    : null;
