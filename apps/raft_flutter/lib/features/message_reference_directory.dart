import 'package:flutter/foundation.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import '../data/workspace_entity_directory.dart';
import 'private_route_guard.dart';

class MessageReferenceDirectory extends ChangeNotifier {
  MessageReferenceDirectory(this.w) : store = w.services.entityDirectory {
    observed = directoryAuthority(w);
    store.addListener(storeChanged);
    w.addListener(changed);
    store.ensureAuthors();
    stamp = currentStamp;
  }
  final WorkspaceController w;
  final WorkspaceEntityDirectory store;
  bool ended = false;
  String? observed;
  Object? stamp;
  int referencesRevision = -1;
  List<RaftTextReference> cachedReferences = const [];

  String? get scope => ended ? null : directoryAuthority(w);
  bool get loading => !ended && store.authorsLoading;

  int get requestRevision => store.agentRequestRevision;
  int get acceptedRevision => store.agentRevision;

  int get revision => store.authorRevision;

  List<Map<String, dynamic>> get agents =>
      ended ? const [] : store.authorAgents;
  List<Map<String, dynamic>> get members =>
      ended ? const [] : store.authorMembers;

  List<RaftTextReference> get references {
    if (ended) return const [];
    final current = store.authorRevision;
    if (current != referencesRevision) {
      referencesRevision = current;
      cachedReferences = buildReferences(agents, members);
    }
    return cachedReferences;
  }

  Object get currentStamp => (
    directoryAuthority(w),
    store.authorRevision,
    store.agentRequestRevision,
    store.authorsLoading,
  );

  void storeChanged() {
    if (ended) return;
    final next = currentStamp;
    if (next == stamp) return;
    stamp = next;
    notifyListeners();
  }

  void changed() {
    if (ended) return;
    final next = directoryAuthority(w);
    if (observed == next) return;
    observed = next;
    store.ensureAuthors();
    stamp = currentStamp;
    notifyListeners();
  }

  void refresh() {
    if (ended) return;
    store.revalidateAuthors();
    storeChanged();
  }

  static List<RaftTextReference> buildReferences(
    List<Map<String, dynamic>> agents,
    List<Map<String, dynamic>> members,
  ) {
    final result = <String, Map<String, RaftTextReference>>{};
    void add(String text, String href, [String? label]) {
      result.putIfAbsent(text, () => {})[href] = RaftTextReference(
        text: text,
        href: href,
        label: label,
      );
    }

    void read(List<Map<String, dynamic>> rows, String kind) {
      for (final row in rows) {
        if (kind == 'agent' && row['deletedAt'] != null) continue;
        final name = row['name'],
            id = kind == 'user' ? row['userId'] ?? row['id'] : row['id'];
        if (name is! String || name.isEmpty || id is! String) continue;
        final href = Uri(
          scheme: 'raft-ref',
          host: 'mention',
          pathSegments: [kind, id],
        ).toString();
        final display = row['displayName'];
        add(
          '@$name',
          href,
          display is String && display.isNotEmpty && display != name
              ? '@$display'
              : null,
        );
        add('@$name~${kind == 'user' ? 'human' : 'agent'}', href);
      }
    }

    read(agents, 'agent');
    read(members, 'user');
    return List.unmodifiable([
      for (final targets in result.values)
        if (targets.length == 1) targets.values.single,
    ]);
  }

  @override
  void dispose() {
    ended = true;
    w.removeListener(changed);
    store.removeListener(storeChanged);
    cachedReferences = const [];
    super.dispose();
  }
}
