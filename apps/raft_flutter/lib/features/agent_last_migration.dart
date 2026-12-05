import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import 'agent_migration_panel.dart';
import 'agent_migration_presentation.dart';
import 'agent_migration_retry.dart';

class AgentLastMigration extends StatefulWidget {
  const AgentLastMigration({
    super.key,
    required this.migration,
    required this.machines,
    required this.retry,
    required this.formatTimestamp,
    required this.failurePanel,
    required this.openComputer,
    required this.openMember,
    this.onDismiss,
  });

  final Map<String, dynamic> migration;
  final List<Map<String, dynamic>> machines;
  final MigrationRetryDetails? retry;
  final String Function(String) formatTimestamp;
  final Widget? failurePanel;
  final ValueChanged<String> openComputer, openMember;

  /// Closes this failed move (Web `LastMigration` dismiss). Null when there is
  /// nothing to close: a move that did not fail, or one already closed.
  final Future<void> Function()? onDismiss;

  @override
  State<AgentLastMigration> createState() => _AgentLastMigrationState();
}

class _AgentLastMigrationState extends State<AgentLastMigration> {
  late bool _open = widget.failurePanel != null;
  bool _dismissing = false;
  MigrationPresentation? _dismissError;

  /// Web `LastMigration` `dismiss`: on any refusal the reason is shown here
  /// and the card stays, because the move was not closed.
  Future<void> _dismiss() async {
    final dismiss = widget.onDismiss;
    if (dismiss == null || _dismissing) return;
    setState(() {
      _dismissing = true;
      _dismissError = null;
    });
    try {
      await dismiss();
    } catch (error) {
      if (mounted) {
        setState(
          () => _dismissError = migrationStatusErrorPresentation(error),
        );
      }
    } finally {
      if (mounted) setState(() => _dismissing = false);
    }
  }

  static String _dismissLabel(BuildContext context) =>
      raftTextKeyed(context, 'Dismiss', 'agent.migration.dismissFailed');

  @override
  Widget build(BuildContext context) {
    final migration = widget.migration;
    final failed = widget.failurePanel != null;
    String computer(Object? id) => MigrationText('{computer}', {
      'computer': migrationComputerLabel(widget.machines, id),
    }).text(context);
    final source = computer(migration['sourceMachineId']);
    final target = computer(migration['targetMachineId']);
    Widget? computerLink(Object? id, String name) {
      if (id is! String ||
          !widget.machines.any((machine) => machine['id'] == id)) {
        return null;
      }
      return RaftTextLink(
        label: name,
        variant: RaftTextLinkVariant.strong,
        onPressed: () => widget.openComputer(id),
      );
    }

    final starter = migration['initiatedBy'];
    final startedBy = starter is Map
        ? [
            starter['displayName'],
            starter['name'],
          ].whereType<String>().where((name) => name.isNotEmpty).firstOrNull
        : null;
    final stamp =
        migration[failed ? 'abortedAt' : 'completedAt'] ??
        migration['updatedAt'];
    final finished = stamp is String ? widget.formatTimestamp(stamp) : null;
    final outcome = raftText(context, failed ? 'Failed' : 'Completed');
    final summary = [
      '$source → $target',
      ?startedBy,
      ?finished,
      outcome,
    ].join(' · ');
    final tokens = RaftTokens.of(context);
    final style = tokens.scale(
      RaftTypeScale.caption,
      color: tokens.ui.foregroundMuted,
    );
    final title = raftText(context, 'Last migration');
    final retry = widget.retry;
    final ref = '${migration['migrationRef']}';
    final dismissError = _dismissError;
    final card = RaftCollapsibleSectionHeader(
      label: '$title $summary',
      expanded: _open,
      leadingDisclosure: true,
      gap: RaftSpace.x3,
      disclosureKey: const ValueKey('agent-last-migration-toggle'),
      onExpandedChanged: (value) => setState(() => _open = value),
      // Closing is a quiet icon action at the row's end, outside the
      // disclosure target: the row stays one toggle.
      action: widget.onDismiss == null
          ? null
          : RaftButton(
              key: const ValueKey('agent-last-migration-dismiss'),
              glyph: RaftGlyph.x,
              tone: RaftButtonRecipeVariant.ghost,
              size: RaftButtonRecipeSize.iconSm,
              // Thirteen Web keys say "Dismiss" in English and not in every
              // language (es "Descartar", ru "Скрыть"): this one is the
              // migration notice's (agent.migration.dismissFailed).
              tooltip: _dismissLabel(context),
              semanticLabel: _dismissLabel(context),
              onPressed: _dismissing ? null : _dismiss,
            ),
      labelSpan: TextSpan(
        style: style,
        children: [
          TextSpan(
            text: title,
            style: tokens.scale(
              RaftTypeScale.caption,
              color: tokens.ui.foregroundMuted,
              weight: FontWeight.w600,
            ),
          ),
          TextSpan(text: '  $summary'),
        ],
      ),
      children: [
        RaftListRowGroup(
          key: const ValueKey('agent-last-migration-body'),
          children: [
            Padding(
              padding: const EdgeInsets.all(RaftSpace.x3),
              child:
                  widget.failurePanel ??
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (retry != null) ...[
                        RaftCssText(retry.note(context), style: style),
                        const SizedBox(height: RaftSpace.x3),
                      ],
                      RaftDescriptionList(
                        entries: [
                          ...?retry?.entries(
                            context,
                            failed: false,
                            completed: true,
                          ),
                          RaftDescriptionEntry(
                            raftText(context, 'Source computer'),
                            source,
                            detailsChild: computerLink(
                              migration['sourceMachineId'],
                              source,
                            ),
                          ),
                          RaftDescriptionEntry(
                            raftText(context, 'Target computer'),
                            target,
                            detailsChild: computerLink(
                              migration['targetMachineId'],
                              target,
                            ),
                          ),
                          if (startedBy != null)
                            RaftDescriptionEntry(
                              raftText(context, 'Started by'),
                              startedBy,
                              detailsChild: switch (starter['id']) {
                                final String id => RaftTextLink(
                                  label: startedBy,
                                  variant: RaftTextLinkVariant.strong,
                                  onPressed: () => widget.openMember(id),
                                ),
                                _ => null,
                              },
                            ),
                          if (finished != null)
                            RaftDescriptionEntry(
                              raftText(context, 'Finished'),
                              finished,
                            ),
                          RaftDescriptionEntry(
                            raftText(context, 'Migration ID'),
                            ref,
                            detailsChild: MigrationReference(
                              migrationRef: ref,
                              valueOnly: true,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
            ),
          ],
        ),
      ],
    );
    if (dismissError == null) return card;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        card,
        const SizedBox(height: RaftSpace.x3),
        RaftBanner(
          key: const ValueKey('agent-last-migration-dismiss-error'),
          status: RaftBannerRecipeStatus.warning,
          size: RaftBannerRecipeSize.sm,
          descriptionBuilder: (style) =>
              MigrationErrorContent(presentation: dismissError, style: style),
        ),
      ],
    );
  }
}
