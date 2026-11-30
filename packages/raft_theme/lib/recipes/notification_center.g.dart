// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftNotificationCenterRecipeViewport { desktop('desktop'), mobile('mobile'); const RaftNotificationCenterRecipeViewport(this.css); final String css; }
enum RaftNotificationCenterRecipeSize { sm('sm'), md('md'), lg('lg'); const RaftNotificationCenterRecipeSize(this.css); final String css; }
enum RaftNotificationCenterRecipeStatus { error('error'), warning('warning'), info('info'), success('success'); const RaftNotificationCenterRecipeStatus(this.css); final String css; }
class RaftNotificationCenterRecipeStyle extends RaftRecipeSlots {
  RaftNotificationCenterRecipeStyle({required RaftSlotStyle trigger, required RaftSlotStyle triggerIcon, required RaftSlotStyle triggerBell, required RaftSlotStyle triggerDot, required RaftSlotStyle popup, required RaftSlotStyle header, required RaftSlotStyle title, required RaftSlotStyle count, required RaftSlotStyle scroller, required RaftSlotStyle list, required RaftSlotStyle item, required RaftSlotStyle itemRow, required RaftSlotStyle itemIcon, required RaftSlotStyle itemContent, required RaftSlotStyle itemTitle, required RaftSlotStyle itemBody, required RaftSlotStyle itemActions, required RaftSlotStyle actionButton}) : super([trigger, triggerIcon, triggerBell, triggerDot, popup, header, title, count, scroller, list, item, itemRow, itemIcon, itemContent, itemTitle, itemBody, itemActions, actionButton], RaftNotificationCenterRecipe.slotNames);
  const RaftNotificationCenterRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get trigger => slotAt(0); RaftSlotStyle get triggerIcon => slotAt(1); RaftSlotStyle get triggerBell => slotAt(2); RaftSlotStyle get triggerDot => slotAt(3); RaftSlotStyle get popup => slotAt(4); RaftSlotStyle get header => slotAt(5); RaftSlotStyle get title => slotAt(6); RaftSlotStyle get count => slotAt(7); RaftSlotStyle get scroller => slotAt(8); RaftSlotStyle get list => slotAt(9); RaftSlotStyle get item => slotAt(10); RaftSlotStyle get itemRow => slotAt(11); RaftSlotStyle get itemIcon => slotAt(12); RaftSlotStyle get itemContent => slotAt(13); RaftSlotStyle get itemTitle => slotAt(14); RaftSlotStyle get itemBody => slotAt(15); RaftSlotStyle get itemActions => slotAt(16); RaftSlotStyle get actionButton => slotAt(17);
}
abstract final class RaftNotificationCenterRecipe {
  static const String recipeName = 'notificationCenter';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftNotificationCenterRecipeStyle resolve({RaftNotificationCenterRecipeViewport? viewport, RaftNotificationCenterRecipeSize? size, bool? read, RaftNotificationCenterRecipeStatus? status, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftNotificationCenterRecipeStyle._(_r.eval([viewport?.css, size?.css, read?.toString(), status?.css], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(101);
}
