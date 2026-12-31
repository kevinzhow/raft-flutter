import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/app_install_expectation.dart';
import '../data/source_list_format.dart';
import '../data/word_diff.dart';
import 'connected_app_consent.dart';
import 'icu_message.dart';
import 'management_support.dart';

/// Web `APP_WHEN_TO_USE_MAX_CODE_POINTS`: how long an app's When to use may
/// be, in code points after trimming.
const appWhenToUseMaxCodePoints = 160;

/// One field of an app's agent text, as the App editor names it where the
/// publisher writes it (Web AppUpdateReviewDialog `TEXT_FIELDS`).
enum AppTextField {
  name('App name'),
  description('Description'),
  whenToUse('When to use');

  const AppTextField(this.label);

  /// The English label, as every other catalog key here.
  final String label;

  String _asRead(ConnectedAppPromptText? text) => switch (this) {
    AppTextField.name => text?.nameAsRead ?? '',
    AppTextField.description => text?.descriptionAsRead ?? '',
    AppTextField.whenToUse => text?.whenToUseAsRead ?? '',
  };
}

/// One field of the agent text an update confirms, before and after, exactly
/// as agents read it.
class AppUpdateTextChange {
  const AppUpdateTextChange({
    required this.field,
    required this.before,
    required this.after,
  });

  final AppTextField field;

  /// What agents read now ([before], empty before any confirmation) and what
  /// approving confirms ([after]).
  final String before, after;

  bool get changed => before != after;

  /// [before] and [after] word by word, in reading order.
  List<WordDiffPart> get words => wordDiff(before, after);
}

/// The agent text field by field (Web `TextSection`). A field empty before
/// and after is left out; an unchanged one still shows, because Approve
/// update confirms the whole text either way.
List<AppUpdateTextChange> appUpdateTextChanges(
  ConnectedAppPromptText? before,
  ConnectedAppPromptText after,
) {
  final changes = <AppUpdateTextChange>[];
  for (final field in AppTextField.values) {
    final change = AppUpdateTextChange(
      field: field,
      before: field._asRead(before),
      after: field._asRead(after),
    );
    if (change.before.isNotEmpty || change.after.isNotEmpty) {
      changes.add(change);
    }
  }
  return changes;
}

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

/// A kind of change the banner names, in the order it names them (Web
/// appUpdateReview.ts `AppUpdateChangeKind`).
enum AppUpdateChangeKind {
  // One literal per catalog key, however long the line: a key split across
  // adjacent literals matches no entry.
  scopes(
    '{count, plural, one {asks for one more sign-in permission} other {asks for # more sign-in permissions}}',
  ),
  groups('reads more server data'),
  text('changed its text for agents'),
  endpoint('changed where its card buttons send presses');

  const AppUpdateChangeKind(this.phrase);

  /// What the banner says this kind is, as a catalog key.
  final String phrase;
}

/// What waits for approval, kind by kind. Removed scopes and groups are not
/// among them: they take effect without an approval, so the banner, which
/// says none of this takes effect before one, doesn't name them (Web
/// `appUpdateChangeKinds`).
List<AppUpdateChangeKind> appUpdateChangeKinds(AppUpdateReview review) => [
  if (review.scopes.added.isNotEmpty) AppUpdateChangeKind.scopes,
  if (review.groups.added.isNotEmpty) AppUpdateChangeKind.groups,
  if (review.text != null) AppUpdateChangeKind.text,
  if (review.actionEndpoint != null) AppUpdateChangeKind.endpoint,
];

/// The banner's one sentence: what [appName]'s update changes and that none
/// of it takes effect before an approval (Web AppUpdatePending `body`). An
/// update with nothing to approve only says it is there.
String appUpdateChangeSentence(
  BuildContext context,
  AppUpdateReview review,
  String appName,
) {
  final kinds = appUpdateChangeKinds(review);
  if (kinds.isEmpty) {
    return raftFormat(
      context,
      '{app} has an update. Until you approve, agents keep using the current version.',
      {'app': appName},
    );
  }
  return raftFormat(
    context,
    '{app} {changes}. Until you approve, none of this takes effect and agents keep using the current version.',
    {
      'app': appName,
      'changes': joinConjunction([
        for (final kind in kinds)
          icuText(context, kind.phrase, {'count': review.scopes.added.length}),
      ], chinese: Localizations.localeOf(context).languageCode == 'zh'),
    },
  );
}

/// Where Approve update is, for the open review (Web AppUpdateReviewDialog
/// `approving` and `error`).
sealed class AppUpdateApproval {
  const AppUpdateApproval();
}

/// Nothing sent yet.
final class AppUpdateIdle extends AppUpdateApproval {
  const AppUpdateIdle();
}

/// An approval is in flight: a second Approve update, Not now, the X, Escape
/// and Back all do nothing until it answers.
final class AppUpdateApproving extends AppUpdateApproval {
  const AppUpdateApproving();
}

/// The server refused the approval. [message] stays in the review, which
/// stays open, and goes with it when it closes.
final class AppUpdateRefused extends AppUpdateApproval {
  const AppUpdateRefused(this.message);

  final String message;
}

/// Everything the review draws, as one value: the update that waits for an
/// admin and where its Approve update is. The review is a route of its own,
/// so its host publishes this and the route follows it; the two are read from
/// the same moment or not at all.
class AppUpdateReviewContent {
  const AppUpdateReviewContent({required this.review, required this.approval});

  final AppUpdateReview review;
  final AppUpdateApproval approval;
}

/// "Review {app}'s update" (Web AppUpdateReviewDialog), opened by Review
/// update on the installed detail's banner: a section per kind of change the
/// update has, then Not now and Approve update, which approves exactly what
/// is shown. A bottom sheet on a narrow window and the centred dialog from
/// 768, as Web's `narrow="sheet"`; a stray press never closes it (Web
/// `disablePointerDismissal`).
/// The review's own window (Web wraps `AppUpdateReviewDialog` in a `Dialog`
/// with `disablePointerDismissal`): a bottom sheet below 768, the same
/// centered dialog from 768, and at both widths a scrim press and a drag down
/// leave it open. The route is returned so its host can take it away when the
/// page it belongs to moves on.
RaftPresentedRoute<void> appUpdateReviewRoute(
  BuildContext context, {
  required WidgetBuilder builder,
}) => raftFormRoute<void>(
  context,
  guardUnsaved: false,
  dismissible: false,
  dragDismissible: false,
  builder: builder,
);

class AppUpdateReviewDialog extends StatelessWidget {
  const AppUpdateReviewDialog({
    super.key,
    required this.content,
    required this.appName,
    required this.developer,
    required this.groupLabel,
    required this.onApprove,
    required this.onClose,
  });

  /// The update and its approval as the host last published them: the review
  /// is what this says, and nothing else.
  final AppUpdateReviewContent content;
  final String appName;

  /// Who the update is from; empty when the app names nobody.
  final String developer;
  final String Function(String group) groupLabel;
  final VoidCallback onApprove, onClose;

  @override
  Widget build(BuildContext context) {
    final tokens = RaftTokens.of(context);
    String tr(String text) => raftText(context, text);
    final approval = content.approval;
    final approving = approval is AppUpdateApproving;
    final approve = RaftButton(
      key: const ValueKey('app-update-review-approve'),
      label: tr(approving ? 'Approving...' : 'Approve update'),
      busy: approving,
      onPressed: approving ? null : onApprove,
    );
    // Web gates every close on the approval in flight: Escape, Back and the X.
    return PopScope(
      canPop: !approving,
      child: RaftDialog.card(
        title: raftFormat(context, 'Review {app}’s update', {'app': appName}),
        onClose: onClose,
        closeEnabled: !approving,
        contentKey: const ValueKey('app-update-review-dialog'),
        keepSheetFooter: true,
        // Both buttons stay in the footer, which the sheet pins above the
        // bottom: Web's commit in the sheet head (`DialogCommit` `inHead`)
        // does not fit "Approve update" at a large text size.
        footer: RaftButtonWrap(
          children: [
            RaftButton(
              key: const ValueKey('app-update-review-not-now'),
              label: tr('Not now'),
              uiVariant: RaftButtonVariant.ghost,
              onPressed: approving ? null : onClose,
            ),
            approve,
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(RaftSpace.x4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: RaftSpace.x4,
            children: [
              if (developer.isNotEmpty)
                Text(
                  raftFormat(context, 'By {developer}', {
                    'developer': developer,
                  }),
                  style: tokens.scale(
                    RaftTypeScale.callout,
                    color: tokens.ui.foregroundMuted,
                  ),
                ),
              AppUpdateReviewSections(
                review: content.review,
                appName: appName,
                groupLabel: groupLabel,
                style: tokens.scale(RaftTypeScale.callout),
                refusal: switch (approval) {
                  AppUpdateRefused(:final message) => message,
                  _ => null,
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The review of an installed app's update, a section per kind of change it
/// has (Web AppUpdateReviewDialog): login scopes, data groups, the agent
/// text, the card buttons' endpoint; then a refusal, then what approving
/// does.
class AppUpdateReviewSections extends StatelessWidget {
  const AppUpdateReviewSections({
    super.key,
    required this.review,
    required this.appName,
    required this.groupLabel,
    required this.style,
    this.refusal,
  });

  final AppUpdateReview review;
  final String appName;
  final String Function(String group) groupLabel;

  /// The surrounding surface's text style.
  final TextStyle style;

  /// An approval the server refused, above the closing note as Web puts it.
  final String? refusal;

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
        if (text != null) _TextSection(text: text, style: style),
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
        if (refusal case final message?)
          RaftBanner(
            key: const ValueKey('app-update-review-error'),
            size: RaftBannerRecipeSize.sm,
            description: message,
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

/// The agent text, field by field as agents read it, each changed word
/// marked: added on the soft success tint, removed struck on the soft danger
/// tint, in the mono code style (Web AppUpdateReviewDialog `TextSection`;
/// raft_ui has no inline text diff, as raft-ui has none).
class _TextSection extends StatelessWidget {
  const _TextSection({required this.text, required this.style});

  final ({ConnectedAppPromptText? before, ConnectedAppPromptText after}) text;

  /// The surrounding surface's text style.
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final tokens = RaftTokens.of(context);
    final label = tokens.scale(RaftTypeScale.callout, weight: FontWeight.w600);
    final meta = tokens.scale(
      RaftTypeScale.footnote,
      color: tokens.ui.foregroundMuted,
    );
    final hint = text.after.whenToUse?.trim() ?? '';
    // raft_ui has no inline text diff, as raft-ui has none: the soft success
    // and danger tints on the mono code style, `<ins>` and a struck `<del>`.
    final words = tokens.scale(RaftTypeScale.monoCode, mono: true);
    final added = words.copyWith(backgroundColor: tokens.ui['success-soft']);
    final removed = words.copyWith(
      backgroundColor: tokens.ui['danger-soft'],
      decoration: TextDecoration.lineThrough,
    );
    return _Section(
      id: 'app-update-review-text',
      title: raftText(context, 'Text for agents · word by word'),
      note: raftText(
        context,
        'Agents get the approved text the next time they start.',
      ),
      style: style,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: RaftSpace.x3,
        children: [
          for (final change in appUpdateTextChanges(text.before, text.after))
            Column(
              key: ValueKey('app-update-text-${change.field.name}'),
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: RaftSpace.half,
              children: [
                Wrap(
                  spacing: RaftSpace.x2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(raftText(context, change.field.label), style: label),
                    // When to use has a length limit: how much of it the new
                    // text takes.
                    if (change.field == AppTextField.whenToUse &&
                        change.changed &&
                        hint.isNotEmpty)
                      Text(
                        raftFormat(context, '{count} / {max}', {
                          'count': hint.runes.length,
                          'max': appWhenToUseMaxCodePoints,
                        }),
                        style: meta,
                      ),
                  ],
                ),
                Text.rich(
                  TextSpan(
                    children: [
                      for (final part in change.words)
                        TextSpan(
                          text: part.text,
                          style: switch (part.kind) {
                            WordDiffKind.same => null,
                            WordDiffKind.added => added,
                            WordDiffKind.removed => removed,
                          },
                        ),
                    ],
                  ),
                  key: ValueKey('app-update-text-${change.field.name}-words'),
                  style: words,
                ),
              ],
            ),
        ],
      ),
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
