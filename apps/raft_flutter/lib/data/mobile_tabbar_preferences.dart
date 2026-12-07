/// Ids of the mobile bottom-bar tabs. They are the `RaftMobileNavItem` ids the
/// bar has always used (`chat` is Home).
abstract final class MobileTabs {
  static const home = 'chat',
      tasks = 'tasks',
      members = 'members',
      computers = 'computers',
      activity = 'activity',
      search = 'search',
      settings = 'settings';

  /// The phone bar (Web v1.24 MainLayout.tsx MobileTabBar): Home, Activity,
  /// Tasks, Search. The server tab always closes the bar. With
  /// rail_places_v0 on, the four follow the order of the person's
  /// phone-and-tablet list on this server (inMobilePlacesOrder, W45-09-08).
  static const bar = [home, activity, tasks, search];
}
