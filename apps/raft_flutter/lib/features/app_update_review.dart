import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/app_install_expectation.dart';
import 'connected_app_consent.dart';
import 'management_support.dart';

/// One kind of permission an installed app's update changes against this
/// Server's approval: what it adds, removes and keeps (Web
/// lib/appPermissionUpdateChange.ts). Approve update still sends the whole
/// requested set; this only splits it for reading.
class AppPermissionChange {
  factory AppPermissionChange(List<String> requested, List<String> approved) {
    final asked = requested.toSet(), had = approved.toSet();
    return AppPermissionChange._(
      added: [
        for (final value in asked)
          if (!had.contains(value)) value,
      ],
      removed: [
        for (final value in had)
          if (!asked.contains(value)) value,
      ],
      unchanged: [
        for (final value in asked)
          if (had.contains(value)) value,
      ],
    );
  }

  const AppPermissionChange._({
    required this.added,
    required this.removed,
    required this.unchanged,
  });

  /// An update that changes only its text: no scope or group to review.
  static const none = AppPermissionChange._(
    added: [],
    removed: [],
    unchanged: [],
  );

  final List<String> added, removed, unchanged;
}

/// An installed app's update that waits on an admin (Web
/// features/apps/appUpdateReview.ts `AppUpdateReview`): the scopes and groups
/// it adds and removes, its agent text before and after, a card-button
/// endpoint it changed, and what Approve update records.
class AppUpdateReview {
  const AppUpdateReview._({
    required this.scopes,
    required this.groups,
    required this.text,
    required this.actionEndpoint,
    required this.approval,
  });

  /// From GET .../install/app-notifications; null while nothing waits on an
  /// admin. The text is read only with app_prompt_text_consent
  /// ([textConsent]), as Web does.
  static AppUpdateReview? read(
    Map<String, dynamic> state, {
    required bool textConsent,
    String? service,
  }) {
    final text = textConsent ? managementMap(state['prompt_text']) : const {};
    final current = managementMap(text['current']);
    final after = text['confirmation_required'] == true
        ? ConnectedAppPromptText.read(current, service: service)
        : null;
    final permissions = state['approval_required'] == true;
    if (!permissions && after == null) return null;
    final requestedScopes = managementStrings(state['requested_scopes']);
    final requestedGroups = managementStrings(state['requested_groups']);
    final endpoint = changedActionEndpoint(state['action_endpoint']);
    return AppUpdateReview._(
      scopes: permissions
          ? AppPermissionChange(
              requestedScopes,
              managementStrings(state['approved_scopes']),
            )
          : AppPermissionChange.none,
      groups: permissions
          ? AppPermissionChange(
              requestedGroups,
              managementStrings(state['approved_groups']),
            )
          : AppPermissionChange.none,
      text: after == null
          ? null
          : (
              before: ConnectedAppPromptText.read(
                text['confirmed'],
                service: service,
              ),
              after: after,
            ),
      actionEndpoint: endpoint,
      approval: AppInstallExpectation(
        scopes: requestedScopes,
        groups: requestedGroups,
        textRevisionId: switch (current['id']) {
          final String id when id.isNotEmpty => id,
          _ => null,
        },
        actionEndpoint: endpoint?.current,
      ),
    );
  }

  final AppPermissionChange scopes, groups;
  final ({ConnectedAppPromptText? before, ConnectedAppPromptText after})? text;
  final ({String current, String? allowed})? actionEndpoint;

  /// What Approve update sends: everything shown, exactly.
  final AppInstallExpectation approval;

  bool get removes => scopes.removed.isNotEmpty || groups.removed.isNotEmpty;
}

/// The review of an installed app's update, a section per kind of change it
/// has (Web AppUpdateReviewDialog): login scopes, data groups, the agent
/// text, the card buttons' endpoint; then what approving does.
class AppUpdateReviewSections extends StatelessWidget {
  const AppUpdateReviewSections({
    super.key,
    required this.review,
    required this.appName,
    required this.groupLabel,
    required this.style,
  });

  final AppUpdateReview review;
  final String appName;
  final String Function(String group) groupLabel;

  /// The surrounding banner's text style.
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final tokens = RaftTokens.of(context);
    String tr(String text) => raftText(context, text);
    final detailsStyle = tokens.scale(RaftTypeScale.callout);
    final text = review.text;
    final endpoint = review.actionEndpoint;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RaftSpace.x4,
      children: [
        if (review.scopes.added.isNotEmpty || review.scopes.removed.isNotEmpty)
          _PermissionSection(
            id: 'app-update-review-scopes',
            title: tr('Sign-in and agent permissions'),
            change: review.scopes,
            style: style,
            name: (scope) => Text.rich(
              raftInlineCodeSpan(context, scope, within: detailsStyle),
              style: detailsStyle,
            ),
            description: connectedAppScopeDescription,
          ),
        if (review.groups.added.isNotEmpty || review.groups.removed.isNotEmpty)
          _PermissionSection(
            id: 'app-update-review-groups',
            title: tr('Server data it reads on its own'),
            change: review.groups,
            style: style,
            name: (group) => Text(
              groupLabel(group),
              style: tokens.scale(
                RaftTypeScale.callout,
                weight: FontWeight.w600,
              ),
            ),
            description: connectedAppGroupSummary,
          ),
        if (text != null)
          _Section(
            id: 'app-update-review-text',
            title: tr('Text added to agent prompts'),
            note: tr('Agents get the approved text the next time they start.'),
            style: style,
            child: ConnectedAppPromptComparison(
              before: text.before,
              after: text.after,
              beforeTitle: 'Agents use now',
              afterTitle: 'After you confirm',
            ),
          ),
        if (endpoint != null)
          _Section(
            id: 'app-update-review-endpoint',
            title: raftTextKeyed(
              context,
              'Card buttons',
              'apps.detail.inRaft.cards.title',
            ),
            style: style,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: RaftSpace.x2,
              children: [
                Text(
                  raftFormat(
                    context,
                    'When a member presses a button on a card, Raft sends the press, and who pressed it, to an address of {app}’s. This update changes that address.',
                    {'app': appName},
                  ),
                  style: style,
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: RaftSpace.x2,
                  children: [
                    Expanded(
                      child: switch (endpoint.allowed) {
                        final allowed? => Text(
                          allowed,
                          style: tokens
                              .scale(
                                RaftTypeScale.footnote,
                                mono: true,
                                color: tokens.ui.foregroundMuted,
                              )
                              .copyWith(decoration: TextDecoration.lineThrough),
                        ),
                        null => const SizedBox.shrink(),
                      },
                    ),
                    RaftBadge(
                      label: tr('New address'),
                      appearance: RaftBadgeRecipeAppearance.soft,
                      variant: RaftBadgeRecipeVariant.success,
                    ),
                  ],
                ),
                RaftCopyableCode(
                  endpoint.current,
                  copyLabel: tr('Copy action endpoint'),
                ),
              ],
            ),
          ),
        Text(
          tr(
            review.removes
                ? 'Removed permissions take effect now, without approval. Until you approve, agents keep using the current version.'
                : 'Until you approve, agents keep using the current version.',
          ),
          style: style,
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.id,
    required this.title,
    required this.style,
    required this.child,
    this.note,
  });

  final String id, title;
  final String? note;
  final TextStyle style;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = RaftTokens.of(context);
    return Column(
      key: ValueKey(id),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RaftSpace.x2,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: tokens.scale(
              RaftTypeScale.callout,
              weight: FontWeight.w600,
              color: style.color,
            ),
          ),
        ),
        if (note case final note?)
          Text(
            note,
            style: tokens.scale(
              RaftTypeScale.footnote,
              color: tokens.ui.foregroundMuted,
            ),
          ),
        child,
      ],
    );
  }
}

/// The scopes or the groups an update changes: what it adds, then what it
/// removes, then the ones it keeps folded behind one row (Approve update
/// records the whole set, so every one of them is here to read).
class _PermissionSection extends StatefulWidget {
  const _PermissionSection({
    required this.id,
    required this.title,
    required this.change,
    required this.style,
    required this.name,
    required this.description,
  });

  final String id, title;
  final AppPermissionChange change;
  final TextStyle style;
  final Widget Function(String value) name;
  final String Function(String value) description;

  @override
  State<_PermissionSection> createState() => _PermissionSectionState();
}

class _PermissionSectionState extends State<_PermissionSection> {
  bool open = false;

  @override
  Widget build(BuildContext context) {
    final tokens = RaftTokens.of(context);
    String tr(String text) => raftText(context, text);
    final change = widget.change;
    Widget row(String value, String mark) {
      final removed = mark == 'removed';
      return Column(
        key: ValueKey('app-update-item-$mark-$value'),
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: RaftSpace.half,
        children: [
          Wrap(
            spacing: RaftSpace.x1_5,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              widget.name(value),
              if (mark != 'unchanged')
                RaftBadge(
                  label: tr(removed ? 'Dropped' : 'Newly requested'),
                  appearance: RaftBadgeRecipeAppearance.soft,
                  variant: removed
                      ? RaftBadgeRecipeVariant.danger
                      : RaftBadgeRecipeVariant.success,
                ),
            ],
          ),
          Text(
            tr(widget.description(value)),
            style: tokens
                .scale(RaftTypeScale.footnote, color: tokens.ui.foregroundMuted)
                .copyWith(
                  decoration: removed ? TextDecoration.lineThrough : null,
                ),
          ),
        ],
      );
    }

    return _Section(
      id: widget.id,
      title: widget.title,
      style: widget.style,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: RaftSpace.x2,
        children: [
          for (final value in change.added) row(value, 'added'),
          for (final value in change.removed) row(value, 'removed'),
          if (change.unchanged.isNotEmpty) ...[
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: RaftButton(
                key: ValueKey('${widget.id}-unchanged-toggle'),
                label: raftFormat(context, '{count} more unchanged', {
                  'count': change.unchanged.length,
                }),
                glyph: open ? RaftGlyph.chevronDown : RaftGlyph.chevronRight,
                tone: RaftButtonRecipeVariant.ghost,
                size: RaftButtonRecipeSize.sm,
                expanded: open,
                onPressed: () => setState(() => open = !open),
              ),
            ),
            if (open)
              for (final value in change.unchanged) row(value, 'unchanged'),
          ],
        ],
      ),
    );
  }
}
