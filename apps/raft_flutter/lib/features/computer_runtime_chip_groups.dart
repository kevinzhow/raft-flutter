import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart' show raftText;

import 'agent_runtime_catalog.dart' show runtimeInfos;

typedef ComputerRuntimeOption = ({
  String id,
  String name,
  bool inProcess,
  bool experimental,
});

final List<ComputerRuntimeOption> computerRuntimeOptions = [
  for (final r in runtimeInfos)
    if (r.supported && !r.deprecated)
      (
        id: r.id,
        name: r.name,
        inProcess: r.binary.isEmpty,
        experimental: r.experimental,
      ),
];

class ComputerRuntimeChipGroups {
  const ComputerRuntimeChipGroups({
    required this.detected,
    required this.updateComputer,
    required this.notInstalled,
  });

  final List<ComputerRuntimeOption> detected;

  final List<ComputerRuntimeOption> updateComputer;

  final List<ComputerRuntimeOption> notInstalled;
}

ComputerRuntimeChipGroups computerRuntimeChipGroups(
  Iterable<String> machineRuntimeIds,
) {
  final reported = machineRuntimeIds.toSet();
  final detected = <ComputerRuntimeOption>[];
  final update = <ComputerRuntimeOption>[];
  final missing = <ComputerRuntimeOption>[];
  for (final r in computerRuntimeOptions) {
    if (reported.contains(r.id)) {
      detected.add(r);
    } else if (r.inProcess) {
      update.add(r);
    } else {
      missing.add(r);
    }
  }
  return ComputerRuntimeChipGroups(
    detected: detected,
    updateComputer: update,
    notInstalled: missing,
  );
}

String computerRuntimeLabel(BuildContext context, ComputerRuntimeOption r) =>
    r.experimental
    ? '${r.name}${raftText(context, ' (experimental)')}'
    : r.name;
