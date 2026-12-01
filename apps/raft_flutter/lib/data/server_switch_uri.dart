import 'raft_location.dart';

Uri serverSwitchUri(RaftLocation? current, String slug) {
  final route = current?.route;
  return RaftLocation.at(
    serverSlug: slug,
    route:
        const {
          RaftRoute.activity,
          RaftRoute.tasks,
          RaftRoute.search,
        }.contains(route)
        ? route!
        : RaftRoute.home,
  ).uri;
}
