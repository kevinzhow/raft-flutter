import '../features/artifacts/artifact_models.dart';
import 'workspace_panes.dart';

/// Raft addresses are never framed as external web pages.
({ObjectRef? artifact, bool raft}) raftOwnPageOf(
  ObjectRef ref,
  Iterable<String> appHosts,
) {
  if (ref.kind != 'page' || ref.fields['app'] != null) {
    return (artifact: null, raft: false);
  }
  final raw = ref.fields['url'];
  final uri = raw is String ? Uri.tryParse(raw) : null;
  if (uri == null) return (artifact: null, raft: false);
  final hosts = appHosts.map((host) => host.toLowerCase()).toList();
  final raft = hosts.contains(uri.host.toLowerCase());
  final target = artifactLinkTarget(raw as String, hosts);
  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  final at = segments.indexWhere((s) => parseArtifactId(s) != null);
  final rest = at < 0 ? <String>[] : segments.sublist(at + 1);
  if (target != null &&
      at >= 0 &&
      (rest.isEmpty ||
          (rest.length == 2 &&
              rest[0] == 'v' &&
              RegExp(r'^\d+$').hasMatch(rest[1])))) {
    return (
      artifact: ObjectRef('artifact', {
        'artifactId': target.id,
        'version': target.version,
      }),
      raft: raft,
    );
  }
  return (artifact: null, raft: raft);
}
