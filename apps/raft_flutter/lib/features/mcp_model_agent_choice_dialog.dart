// Which Agents, with a checkbox per Agent and a search box (Web v1.71.2
// components/settings/mcpApps/accountModel/McpModelAgentChoiceDialog.tsx):
// the shared account's 选择 Agent (ticked = uses it, unticked = excluded), the
// no-sign-in App's Agents, and a personal account's given Agents. Save hands
// the ticked Agents to onSave; a refusal stays in the dialog.

import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/cause_notice.dart';
import 'mcp_model_agent_items.dart';

const int _searchFrom = 6;

class McpModelAgentChoiceDialog extends StatefulWidget {
  const McpModelAgentChoiceDialog({
    super.key,
    required this.title,
    this.note,
    required this.items,
    required this.initial,
    this.requireOne = false,
    required this.onSave,
    required this.onClose,
    required this.testId,
  });

  final String title;

  /// One consequence line under the title.
  final String? note;
  final List<McpModelAgentItem> items;
  final List<String> initial;

  /// Save needs at least one ticked Agent.
  final bool requireOne;

  /// Saves the ticked Agents; throws an Object to show when refused.
  final Future<void> Function(List<String> agentIds) onSave;
  final VoidCallback onClose;
  final String testId;

  @override
  State<McpModelAgentChoiceDialog> createState() =>
      _McpModelAgentChoiceDialogState();
}

class _McpModelAgentChoiceDialogState extends State<McpModelAgentChoiceDialog> {
  late final Set<String> value = {...widget.initial};
  final search = TextEditingController();
  final searchFocus = FocusNode();
  bool saving = false;
  final _failure = CauseNotice();

  @override
  void dispose() {
    search.dispose();
    searchFocus.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (saving) return;
    setState(() {
      saving = true;
      _failure.clear();
    });
    try {
      await widget.onSave([
        for (final id in widget.initial)
          if (value.contains(id)) id,
        for (final id in value)
          if (!widget.initial.contains(id)) id,
      ]);
      widget.onClose();
    } catch (failure) {
      if (!mounted) return;
      final message = failure is String && failure.isNotEmpty ? failure : null;
      setState(() {
        saving = false;
        _failure.raise(
          message ?? raftText(context, "Couldn't save. Try again."),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    String tr(String text) => raftText(context, text);
    final query = search.text.trim().toLowerCase();
    final visible = [
      for (final item in widget.items)
        if (query.isEmpty || item.name.toLowerCase().contains(query)) item,
    ];
    final save = RaftButton(
      key: ValueKey('${widget.testId}-save'),
      label: tr('Save'),
      busy: saving,
      onPressed: saving || (widget.requireOne && value.isEmpty) ? null : _save,
    );
    return RaftDialog.card(
      title: widget.title,
      onClose: widget.onClose,
      closeEnabled: !saving,
      contentKey: ValueKey(widget.testId),
      footer: RaftButtonWrap(
        children: [
          RaftButton(
            key: ValueKey('${widget.testId}-cancel'),
            label: tr('Cancel'),
            uiVariant: RaftButtonVariant.ghost,
            onPressed: saving ? null : widget.onClose,
          ),
          save,
        ],
      ),
      sheetCommit: save,
      child: Padding(
        padding: const EdgeInsets.all(RaftSpace.x4),
        child: RaftGapColumn(
          gap: RaftSpace.x3,
          children: [
            if (widget.note case final note?)
              Text(
                note,
                style: RaftTokens.of(context).scale(
                  RaftTypeScale.footnote,
                  color: RaftTokens.of(context).muted,
                ),
              ),
            if (_failure.message case final message?)
              RaftBanner(
                key: ValueKey('${widget.testId}-error'),
                description: message,
                size: RaftBannerRecipeSize.sm,
              ),
            if (widget.items.length >= _searchFrom)
              RaftSearchInput(
                controller: search,
                focusNode: searchFocus,
                hint: tr('Search agents'),
                clearLabel: tr('Clear search'),
                onChanged: (_) => setState(() {}),
                onClear: () => setState(search.clear),
              ),
            if (visible.isEmpty)
              RaftAppEditorFootnote(
                widget.items.isEmpty ? 'No agents yet' : 'No matching agents',
              )
            else
              RaftListRowGroup(
                children: [for (final item in visible) _row(item)],
              ),
          ],
        ),
      ),
    );
  }

  Widget _row(McpModelAgentItem item) {
    final on = value.contains(item.agentId);
    void toggle(bool next) => setState(() {
      if (next) {
        value.add(item.agentId);
      } else {
        value.remove(item.agentId);
      }
    });
    return RaftListRow(
      key: ValueKey('${widget.testId}-row-${item.agentId}'),
      variant: RaftListRowVariant.plain,
      disabled: saving,
      onPressed: saving ? null : () => toggle(!on),
      children: [
        RaftListRowBody(
          children: [
            RaftListRowTitle(item.name, localize: false),
            if (item.note case final note?)
              RaftListRowDescription(note, wrap: true),
          ],
        ),
        RaftCheckbox(
          key: ValueKey('${widget.testId}-check-${item.agentId}'),
          value: on,
          semanticLabel: item.name,
          onChanged: saving ? null : toggle,
        ),
      ],
    );
  }
}
