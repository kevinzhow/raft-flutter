import 'package:flutter/foundation.dart';
import 'package:raft_ui/raft_ui.dart' show RaftAgentSelectOption;

@immutable
class RuntimePickerRow {
  const RuntimePickerRow({
    required this.value,
    required this.label,
    required this.disabled,
    required this.capabilityStatus,
    this.availabilitySuffix,
    this.experimental = false,
    this.selectable,
    this.current = false,
  });

  final String value;

  final String label;

  final String? availabilitySuffix;

  final bool experimental;
  final bool disabled;

  final String capabilityStatus;

  final bool? selectable;

  final bool current;

  bool get _selectable => selectable ?? !disabled;
}

@immutable
class RuntimePickerGroupLabels {
  const RuntimePickerGroupLabels({
    required this.current,
    required this.ready,
    required this.notAvailable,
    required this.needsUpdate,
    required this.notInstalled,
  });
  final String current, ready, notAvailable, needsUpdate, notInstalled;
}

const runtimePickerActionValue = '__runtime_picker_show_all__';

RaftAgentSelectOption<String> _option(
  RuntimePickerRow row, {
  required String? group,
  required String? badge,
  required bool suffixInList,
}) => RaftAgentSelectOption<String>(
  row.value,
  row.label,
  enabled: !row.disabled,
  group: group,
  badge: row.experimental ? badge : null,
  suffix: row.availabilitySuffix == null || row.availabilitySuffix!.isEmpty
      ? null
      : row.availabilitySuffix,
  suffixInList: suffixInList,
);

({List<RaftAgentSelectOption<String>> options, bool canToggle})
groupRuntimePickerRows(
  List<RuntimePickerRow> rows, {
  required bool showAll,
  required String selectedValue,
  required RuntimePickerGroupLabels labels,
  required String experimentalLabel,
}) {
  bool unoffered(RuntimePickerRow row) =>
      row.capabilityStatus == 'available' &&
      !row._selectable &&
      row.value != selectedValue;
  final onlyNotInstalled = rows.every(
    (row) =>
        unoffered(row) ||
        (!row.current && row.capabilityStatus == 'not_installed'),
  );
  final showEverything = showAll || onlyNotInstalled;
  final current = <RaftAgentSelectOption<String>>[];
  final ready = <RaftAgentSelectOption<String>>[];
  final notAvailable = <RaftAgentSelectOption<String>>[];
  final needsUpdate = <RaftAgentSelectOption<String>>[];
  final notInstalled = <RaftAgentSelectOption<String>>[];
  var notInstalledCount = 0;
  for (final row in rows) {
    RaftAgentSelectOption<String> inGroup(String group, bool suffixInList) =>
        _option(
          row,
          group: group,
          badge: experimentalLabel,
          suffixInList: suffixInList,
        );
    if (row.current) {
      current.add(inGroup(labels.current, true));
    } else if (row.capabilityStatus == 'available' && !row._selectable) {
      if (row.value == selectedValue) {
        notAvailable.add(inGroup(labels.notAvailable, true));
      }
    } else if (row.capabilityStatus == 'available' || !row.disabled) {
      ready.add(inGroup(labels.ready, true));
    } else if (row.capabilityStatus == 'update_required') {
      needsUpdate.add(inGroup(labels.needsUpdate, false));
    } else {
      notInstalledCount += 1;
      if (showEverything || row.value == selectedValue) {
        notInstalled.add(inGroup(labels.notInstalled, false));
      }
    }
  }
  return (
    options: [
      ...current,
      ...ready,
      ...notAvailable,
      ...needsUpdate,
      ...notInstalled,
    ],
    canToggle: notInstalledCount > 0 && !onlyNotInstalled,
  );
}

List<RaftAgentSelectOption<String>> flatRuntimePickerOptions(
  List<RuntimePickerRow> rows, {
  required String experimentalLabel,
}) => [
  for (final row in rows)
    _option(row, group: null, badge: experimentalLabel, suffixInList: true),
];

RaftAgentSelectOption<String>? runtimeShowAllAction({
  required bool canToggle,
  required bool showAll,
  required String showAllLabel,
  required String installedOnlyLabel,
  required VoidCallback onToggle,
}) => canToggle
    ? RaftAgentSelectOption<String>.action(
        runtimePickerActionValue,
        showAll ? installedOnlyLabel : showAllLabel,
        onAction: onToggle,
      )
    : null;
