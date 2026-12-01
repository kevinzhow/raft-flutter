import '../data/resource_snapshot_cache.dart';

class SearchSnapshot extends PageSnapshot {
  const SearchSnapshot({
    required super.identity,
    required this.windows,
    required this.channelAccess,
  });

  final Map<String, ResourceViewWindow> windows;
  final Map<String, Map<String, dynamic>> channelAccess;
}
