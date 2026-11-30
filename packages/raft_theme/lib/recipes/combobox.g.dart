// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `combobox`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftComboboxRecipeInputOwner {
  group('group'),
  control('control');

  const RaftComboboxRecipeInputOwner(this.css);
  final String css;
}

class RaftComboboxRecipeStyle extends RaftRecipeSlots {
  RaftComboboxRecipeStyle({
    required RaftSlotStyle trigger,
    required RaftSlotStyle triggerCount,
    required RaftSlotStyle triggerIndicator,
    required RaftSlotStyle control,
    required RaftSlotStyle inputGroup,
    required RaftSlotStyle input,
    required RaftSlotStyle positioner,
    required RaftSlotStyle content,
    required RaftSlotStyle header,
    required RaftSlotStyle separator,
    required RaftSlotStyle listFrame,
    required RaftSlotStyle list,
    required RaftSlotStyle item,
    required RaftSlotStyle itemIndicator,
    required RaftSlotStyle label,
    required RaftSlotStyle clear,
    required RaftSlotStyle empty,
    required RaftSlotStyle groupLabel,
    required RaftSlotStyle chips,
    required RaftSlotStyle chip,
    required RaftSlotStyle chipRemove,
  }) : super([
         trigger,
         triggerCount,
         triggerIndicator,
         control,
         inputGroup,
         input,
         positioner,
         content,
         header,
         separator,
         listFrame,
         list,
         item,
         itemIndicator,
         label,
         clear,
         empty,
         groupLabel,
         chips,
         chip,
         chipRemove,
       ], RaftComboboxRecipe.slotNames);
  const RaftComboboxRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get trigger => slotAt(0);
  RaftSlotStyle get triggerCount => slotAt(1);
  RaftSlotStyle get triggerIndicator => slotAt(2);
  RaftSlotStyle get control => slotAt(3);
  RaftSlotStyle get inputGroup => slotAt(4);
  RaftSlotStyle get input => slotAt(5);
  RaftSlotStyle get positioner => slotAt(6);
  RaftSlotStyle get content => slotAt(7);
  RaftSlotStyle get header => slotAt(8);
  RaftSlotStyle get separator => slotAt(9);
  RaftSlotStyle get listFrame => slotAt(10);
  RaftSlotStyle get list => slotAt(11);
  RaftSlotStyle get item => slotAt(12);
  RaftSlotStyle get itemIndicator => slotAt(13);
  RaftSlotStyle get label => slotAt(14);
  RaftSlotStyle get clear => slotAt(15);
  RaftSlotStyle get empty => slotAt(16);
  RaftSlotStyle get groupLabel => slotAt(17);
  RaftSlotStyle get chips => slotAt(18);
  RaftSlotStyle get chip => slotAt(19);
  RaftSlotStyle get chipRemove => slotAt(20);
}

abstract final class RaftComboboxRecipe {
  static const String recipeName = 'combobox';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('inputOwner', ['group', 'control'], null, true),
  ];
  static RaftComboboxRecipeStyle resolve({
    RaftComboboxRecipeInputOwner? inputOwner,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftComboboxRecipeStyle._(
    _r.eval([inputOwner?.css], states, tokens),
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
    'rAYJFQd0cmlnZ2VyDKAHBUNvdW50EKAMHEluZGljYXRvcgdjb250cm9sCmlucHV0R3JvdXAF'
    'kAoJCnBvc2l0aW9uZZgjD2VudAZoZWFkZXIJc2VwYXKIPAoJbGlzdEZyYW1lBIgJBQRpdGVt'
    'DYgEsF4TBWxhYmVsBWNsZWFyBWVtcHR5CmeIYwBMmBYEaGlwcwSIBQAKiAQRUmVtb3ZlqQED'
    'AQEBYZ8BAQcsgAgKAQoCDgQDAQUCBxOADAxIBwUC3wFSdBAEAw8HgBsfAQoewAECLAECAQJI'
    'GQEUCggDFgIBAwQNAQ0CAgcCAQSIQAoIAQG0AQwCDAMEXYAMHQIECTEEBAcCBAEmBARAAT44'
    'DAMDDARgARIFCAENGIAYACOAIgEVEIA5CgIHAwIDCAIOAQQFgGoIBQMJAw0BAiI0gF9EBgEC'
    'AwoDMAsCMAgNFyFclAFgYXGkAQEADAsKUWhMkAEqJIEBnAFLoAFdXlouMTAvQzYfCAkKXJcB'
    'YGJSbH9IogFGDm47iA0TowE3EJIBnwFwERMVHztsYE1xDxCAwSMHGRdqjQEmKCGCAYQBSpkB'
    'ngGlATg5VxQNDhgRO2AnT2hNKSSIGgCagDpBEhA6VVYCpgFxA1+oAXEMUmRtcmZxjwEingGV'
    'AYsBjAEIO2BhggFNhQF8dwRUlwElIwFpBmVpOz10kwEfO6YBlwEriL4CcqEBgMEba06OAYEB'
    'iQFKmgFHngGnASRYMjMsLRwdGhsLepiwAJ6AbxATFQVjSpsBRp8BGVxgYnpvcYDFCDU0UGyO'
    'AYABSpD2BFlbHkMSgCYEgwGHAaGQpQEHhoBYAX51kDUFETs+YGpMkN8EiAF9eASQ2xQQXGxn'
    'YHIFBlNMjgEge3adAUueAQ6RMYCXiSIHWR4/QBGYAQuA6QRsPCUkc4CjCZ4BeROmAWw8kQGA'
    'DwiWAXGKAURFQUKBLwBJgBkrAAAAAQACAAMABAEFFRYABgAHAAgACQAKAAsADAANAA4ADwAQ'
    'ABEAEgATABQ=',
  );
}
