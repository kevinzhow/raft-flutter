import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart' show raftText;

import 'server_runtime_catalog_reads.dart';
import '../data/workspace_controller.dart';
import 'agent_runtime_catalog.dart';

String runtimeDisplayNameOf(String id) =>
    runtimeInfos.where((r) => r.id == id).firstOrNull?.name ?? id;

bool isRuntimeDeprecated(String id) =>
    runtimeInfos.where((r) => r.id == id).firstOrNull?.deprecated ?? false;

bool isRuntimeExperimental(String id) =>
    runtimeInfos.where((r) => r.id == id).firstOrNull?.experimental ?? false;

String runtimeLabelWithStatus(
  BuildContext context,
  String runtime, {
  bool? deprecated,
}) {
  final name = runtimeDisplayNameOf(runtime);
  if (deprecated ?? isRuntimeDeprecated(runtime)) {
    return '$name${raftText(context, ' (deprecated)')}';
  }
  if (isRuntimeExperimental(runtime)) {
    return '$name${raftText(context, ' (experimental)')}';
  }
  return name;
}

String runtimeLabelBesideBadge(
  BuildContext context,
  String runtime, {
  required bool deprecated,
}) {
  final name = runtimeDisplayNameOf(runtime);
  return deprecated ? '$name${raftText(context, ' (deprecated)')}' : name;
}

bool runtimeShowsExperimentalBadge(
  String runtime, {
  required bool deprecated,
}) => !deprecated && isRuntimeExperimental(runtime);

String runtimeAvailabilitySuffixText(
  BuildContext context,
  String runtime,
  Iterable<String> machineRuntimeIds,
) {
  final info = runtimeInfos.where((r) => r.id == runtime).firstOrNull;
  if (info == null) return '';
  if (!info.supported) return raftText(context, ' (coming soon)');
  if (machineRuntimeIds.contains(runtime)) return '';
  return info.binary.isEmpty
      ? raftText(context, ' (update required)')
      : raftText(context, ' (not installed)');
}

final Set<String> creatableRuntimeIds = {
  for (final r in runtimeInfos)
    if (r.supported && !isRuntimeDeprecated(r.id)) r.id,
};

mixin RuntimeDeprecatedHereState<T extends StatefulWidget> on State<T> {
  WorkspaceController get runtimeCatalogWorkspace;

  ServerRuntimeCatalogReads? _catalogReads;

  void _catalogSettled() {
    if (mounted) setState(() {});
  }

  bool deprecatedHere(String runtimeId) {
    final reads = ServerRuntimeCatalogReads.of(runtimeCatalogWorkspace);
    if (!identical(reads, _catalogReads)) {
      _catalogReads?.removeListener(_catalogSettled);
      _catalogReads = reads..addListener(_catalogSettled);
    }
    return reads.deprecatedHere()(runtimeId);
  }

  @override
  void dispose() {
    _catalogReads?.removeListener(_catalogSettled);
    super.dispose();
  }
}
