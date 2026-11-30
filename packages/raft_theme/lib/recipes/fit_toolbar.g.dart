// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `fitToolbar`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftFitToolbarRecipeStyle extends RaftRecipeSlots {
  RaftFitToolbarRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle group,
    required RaftSlotStyle full,
    required RaftSlotStyle short,
    required RaftSlotStyle button,
    required RaftSlotStyle split,
    required RaftSlotStyle splitMain,
    required RaftSlotStyle label,
    required RaftSlotStyle icon,
    required RaftSlotStyle fullIcon,
    required RaftSlotStyle collapsedIcon,
    required RaftSlotStyle picker,
    required RaftSlotStyle pickerValue,
    required RaftSlotStyle chevron,
    required RaftSlotStyle plus,
    required RaftSlotStyle more,
    required RaftSlotStyle scroller,
    required RaftSlotStyle scrollContent,
    required RaftSlotStyle end,
    required RaftSlotStyle search,
    required RaftSlotStyle searchButton,
    required RaftSlotStyle searchSizer,
    required RaftSlotStyle searchSpacer,
    required RaftSlotStyle searchField,
    required RaftSlotStyle searchInput,
  }) : super([
         root,
         group,
         full,
         short,
         button,
         split,
         splitMain,
         label,
         icon,
         fullIcon,
         collapsedIcon,
         picker,
         pickerValue,
         chevron,
         plus,
         more,
         scroller,
         scrollContent,
         end,
         search,
         searchButton,
         searchSizer,
         searchSpacer,
         searchField,
         searchInput,
       ], RaftFitToolbarRecipe.slotNames);
  const RaftFitToolbarRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get group => slotAt(1);
  RaftSlotStyle get full => slotAt(2);
  RaftSlotStyle get short => slotAt(3);
  RaftSlotStyle get button => slotAt(4);
  RaftSlotStyle get split => slotAt(5);
  RaftSlotStyle get splitMain => slotAt(6);
  RaftSlotStyle get label => slotAt(7);
  RaftSlotStyle get icon => slotAt(8);
  RaftSlotStyle get fullIcon => slotAt(9);
  RaftSlotStyle get collapsedIcon => slotAt(10);
  RaftSlotStyle get picker => slotAt(11);
  RaftSlotStyle get pickerValue => slotAt(12);
  RaftSlotStyle get chevron => slotAt(13);
  RaftSlotStyle get plus => slotAt(14);
  RaftSlotStyle get more => slotAt(15);
  RaftSlotStyle get scroller => slotAt(16);
  RaftSlotStyle get scrollContent => slotAt(17);
  RaftSlotStyle get end => slotAt(18);
  RaftSlotStyle get search => slotAt(19);
  RaftSlotStyle get searchButton => slotAt(20);
  RaftSlotStyle get searchSizer => slotAt(21);
  RaftSlotStyle get searchSpacer => slotAt(22);
  RaftSlotStyle get searchField => slotAt(23);
  RaftSlotStyle get searchInput => slotAt(24);
}

abstract final class RaftFitToolbarRecipe {
  static const String recipeName = 'fitToolbar';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('count', ['true', 'false'], null, true),
    RaftRecipeAxis('scroll', ['true', 'false'], null, true),
    RaftRecipeAxis('pinned', ['true', 'false'], null, true),
  ];
  static RaftFitToolbarRecipeStyle resolve({
    bool? count,
    bool? scroll,
    bool? pinned,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftFitToolbarRecipeStyle._(
    _r.eval(
      [count?.toString(), scroll?.toString(), pinned?.toString()],
      states,
      tokens,
    ),
    slotNames,
  );
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = RaftCompiledRecipe(
    raftRecipeEngine,
    recipeName,
    axes,
    'lwQkGQRyb290BWdyb3VwBGZ1bGwFc2hvcnQGYnV0dG9uBXNwbGl0CZAFD01haW4FbGFiZWwE'
    'aWNvbgiILABJgAgJDWNvbGxhcHNlZIgNBwZwaWNrZXILmAYaVmFsdWUHY2hldnJvbgRwbHVz'
    'BG1vcmUIc2NygDQCZXINmAgSQ29udGVudANlbmQGc2VhcmNoDJgGAEKQhQALmAwEU2l6ZXKg'
    'GANTcGFjgGWYDARGaWVsZKALFElucHV0TrMBS7UDcAGFATfcAQEBAoADqAAArYAOCQMwFFgB'
    'LBaTAS3IABiQAH8HAwoEAy5GNgELAUQBeBBeRUALCAEGWhUYUwIBHwoWPjgZNhQVEA8OBx4W'
    'Rhk2EwsCBh0CIBwHCgg5DQw6CwELBiwqOzEvPAIrMAIGLgIGKQIgKAMHCQsAATMCIC0CIBEE'
    'FkY2GwEGBCA/JjIHQTUCNEpHQAYgPhcERCEJSz0XBAknIiMkJQIBSAcekF4GFgNLPhgLHogK'
    'EQU+RR8DEgUATBtDNwUWTTYbQpgXkBYCFgcAgBaAKwsCGkkAAAYBFwEZHBmABSQAAgADAAQA'
    'BQAGAAcACAAJAAoACwEMHgwADQAOAA8GDBgMGh0agAURAgwbDAAQABEAEgATABQAFQAW',
  );
}
