import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import 'open_object.dart';
import 'page_object.dart';
import 'workspace_panes.dart';

final _addressSpace = RegExp(r'\s');

/// The shell's search/open field. Result selection uses the same router
/// transaction as address submission, including replacement and focus transfer.
class WorkspaceNewTab extends StatefulWidget {
  const WorkspaceNewTab({
    super.key,
    required this.workspace,
    required this.router,
    required this.tab,
    required this.visible,
  });
  final WorkspaceController workspace;
  final OpenObjectRouter router;
  final PaneTab tab;
  final bool visible;
  @override
  State<WorkspaceNewTab> createState() => _WorkspaceNewTabState();
}

class _WorkspaceNewTabState extends State<WorkspaceNewTab> {
  final text = TextEditingController();
  final focus = FocusNode();
  Timer? pause;
  int revision = 0;
  List<(String, ObjectRef)> results = [];
  bool loading = false, failed = false;
  @override
  void initState() {
    super.initState();
    requestFocus();
  }

  @override
  void didUpdateWidget(WorkspaceNewTab old) {
    super.didUpdateWidget(old);
    if (widget.visible &&
        (!old.visible || old.tab.openSeq != widget.tab.openSeq)) {
      requestFocus();
    }
  }

  void requestFocus() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.visible) focus.requestFocus();
    });
  }

  Uri? address(String value) {
    final raw = value.trim();
    if (raw.contains(_addressSpace) ||
        (!raw.contains('.') && !raw.contains('://'))) {
      return null;
    }
    final url =
        PageObjects.normalize(raw) ?? PageObjects.normalize('https://$raw');
    return url == null ? null : Uri.parse(url);
  }

  void open(ObjectRef ref) => widget.router.openInShell(
    ref,
    OpenOptions(
      source: OpenSource.newTab,
      openerTab: widget.tab.id,
      asTab: true,
    ),
  );
  void submit(String value) {
    final uri = address(value);
    if (uri != null) {
      open(ObjectRef('page', {'url': '$uri'}));
    } else if (results.isNotEmpty) {
      open(results.first.$2);
    }
  }

  void changed(String value) {
    pause?.cancel();
    final ticket = ++revision;
    if (text.value.composing.isValid && !text.value.composing.isCollapsed) {
      return;
    }
    setState(() {
      results = [];
      failed = false;
      loading = value.trim().isNotEmpty && address(value) == null;
    });
    if (!loading) return;
    pause = Timer(
      const Duration(milliseconds: 200),
      () => search(value.trim(), ticket),
    );
  }

  Future<void> search(String query, int ticket) async {
    try {
      final answers = await Future.wait([
        widget.workspace.client.get(
          '/search',
          query: {'q': query, 'include': 'people', 'limit': 8},
        ),
        widget.workspace.client.get(
          '/tasks/server',
          query: {
            'q': query,
            'sort': 'activity',
            'limit': 8,
            'detail': 'summary',
          },
        ),
      ]);
      if (!mounted || ticket != revision) return;
      final found = <(String, ObjectRef)>[];
      final core = answers[0];
      if (core is Map && core['groups'] is List) {
        for (final group in (core['groups'] as List).whereType<Map>()) {
          if (group['app'] != 'artifacts') continue;
          for (final hit in (group['items'] as List? ?? []).whereType<Map>()) {
            final card = hit['card'];
            if (card is Map && card['id'] is String) {
              found.add((
                '${card['title'] ?? card['id']}',
                ObjectRef('artifact', {'artifactId': card['id']}),
              ));
            }
          }
        }
      }
      final tasks = answers[1];
      if (tasks is Map) {
        for (final task in (tasks['tasks'] as List? ?? []).whereType<Map>()) {
          if (task['id'] is String && task['channelId'] is String) {
            found.add((
              '${task['title'] ?? task['id']}',
              ObjectRef('task', {
                'taskId': task['id'],
                'channelId': task['channelId'],
              }),
            ));
          }
        }
      }
      setState(() {
        results = found;
        loading = false;
      });
    } catch (_) {
      if (mounted && ticket == revision) {
        setState(() {
          loading = false;
          failed = true;
        });
      }
    }
  }

  @override
  void dispose() {
    pause?.cancel();
    revision++;
    text.dispose();
    focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    // Web NewTabPage: Escape with text clears it; on an empty field it does
    // nothing of its own and goes on to the shell (a maximized pane restores).
    onKeyEvent: (node, event) {
      if (event is! KeyDownEvent ||
          event.logicalKey != LogicalKeyboardKey.escape ||
          text.text.isEmpty) {
        return KeyEventResult.ignored;
      }
      text.clear();
      changed('');
      return KeyEventResult.handled;
    },
    child: Padding(
      padding: const EdgeInsets.all(RaftSpace.x4),
      child: Column(
        children: [
          RaftInputGroup(
            controller: text,
            focusNode: focus,
            fieldKey: const ValueKey('shell-new-tab-input'),
            hintText: raftText(context, 'Search or open'),
            onChanged: changed,
            onSubmitted: submit,
          ),
          if (loading) const RaftSpinner(),
          if (!loading &&
              !failed &&
              text.text.isNotEmpty &&
              results.isEmpty &&
              address(text.text) == null)
            Text(raftText(context, 'No results')),
          if (failed)
            RaftButton(
              label: raftText(context, 'Retry'),
              onPressed: () => changed(text.text),
            ),
          Expanded(
            child: ListView.builder(
              itemCount: results.length,
              itemBuilder: (context, index) => RaftButton(
                label: results[index].$1,
                onPressed: () => open(results[index].$2),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
