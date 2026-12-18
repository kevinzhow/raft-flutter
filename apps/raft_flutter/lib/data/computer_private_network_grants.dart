// Web v1.71.2 features/computer/usePrivateNetworkGrants.ts: read-only list of
// private-network grants in force on the current Server for a Computer page.
import 'package:raft_client/raft_client.dart';

typedef ComputerPrivateNetworkPerson = ({String id, String name});

/// One private-network grant in force on this Server (#proj-apps:#169).
class PrivateNetworkGrantInForce {
  PrivateNetworkGrantInForce({
    required this.appId,
    required this.appName,
    required this.origin,
    required List<String> addressRanges,
    required this.updatedAt,
    required this.updatedBy,
  }) : addressRanges = List.unmodifiable(addressRanges);

  final String appId, appName, origin, updatedAt;
  final List<String> addressRanges;
  final ComputerPrivateNetworkPerson? updatedBy;
}

/// The grants in force on this Server and whether they apply to the Computer.
class ComputerPrivateNetworkGrants {
  const ComputerPrivateNetworkGrants({
    required this.grants,
    required this.appliesToComputer,
  });

  static const none = ComputerPrivateNetworkGrants(
    grants: [],
    appliesToComputer: false,
  );

  final List<PrivateNetworkGrantInForce> grants;
  final bool appliesToComputer;

  /// Matches Web `readPrivateNetworkGrants`: any unreadable payload returns
  /// [none] so the section stays hidden rather than drawing partial data.
  static ComputerPrivateNetworkGrants parse(Object? data) {
    if (data is! Map) return none;
    final applies = data['appliesToComputer'];
    final rawGrants = data['grants'];
    if (applies is! bool || rawGrants is! List) return none;
    final parsed = <PrivateNetworkGrantInForce>[];
    for (final item in rawGrants) {
      if (item is! Map) return none;
      final app = item['app'];
      if (app is! Map || app['id'] is! String || app['name'] is! String) {
        return none;
      }
      final origin = item['origin'];
      final ranges = item['addressRanges'];
      final updatedAt = item['updatedAt'];
      if (origin is! String ||
          ranges is! List ||
          ranges.any((r) => r is! String) ||
          updatedAt is! String ||
          !item.containsKey('updatedBy')) {
        return none;
      }
      final by = item['updatedBy'];
      if (by != null &&
          (by is! Map || by['id'] is! String || by['name'] is! String)) {
        return none;
      }
      parsed.add(
        PrivateNetworkGrantInForce(
          appId: app['id'] as String,
          appName: app['name'] as String,
          origin: origin,
          addressRanges: ranges.cast<String>(),
          updatedAt: updatedAt,
          updatedBy: by == null
              ? null
              : (id: by['id'] as String, name: by['name'] as String),
        ),
      );
    }
    return ComputerPrivateNetworkGrants(
      grants: List.unmodifiable(parsed),
      appliesToComputer: applies,
    );
  }
}

/// Read-only `GET /integrations/private-network-grants?machineId=<id>`.
class ComputerPrivateNetworkGrantsApi {
  const ComputerPrivateNetworkGrantsApi(this.client);
  final RaftClient client;

  Future<ComputerPrivateNetworkGrants> read(String machineId) async =>
      ComputerPrivateNetworkGrants.parse(
        await client.get(
          '/integrations/private-network-grants',
          query: {'machineId': machineId},
        ),
      );
}
