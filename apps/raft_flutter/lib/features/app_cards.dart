// The Apps page's cards in words (Web 1.45 appCardSource.ts, AppCard.tsx's
// state words, YoursAppsList.tsx, DiscoverAppsList.tsx): an [AppView] made
// into a [RaftAppCard] for Yours or Discover.
import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import 'app_view.dart';
import 'integrations_views.dart' show integrationInitials;
import 'yours_apps.dart';

/// The source line's parts, in order: where it came from (internal, added
/// with an MCP URL and its server's host, shared, or its publisher, else
/// Raft's listing), then how widely it is used ([reach] false leaves it out).
List<String> appCardSourceParts(
  BuildContext context,
  AppView app, {
  String? creatorName,
  bool reach = true,
}) {
  String tr(String text) => raftText(context, text);
  final parts = <String>[];
  switch (app.origin) {
    case AppOrigin.internal:
      parts.add(
        creatorName == null
            ? tr('Built in-house')
            : raftFormat(context, 'Built in-house · by {name}', {
                'name': creatorName,
              }),
      );
    case AppOrigin.url:
      parts.add(tr('Custom MCP'));
      if (app.endpointHost case final host?) parts.add(host);
    case AppOrigin.shared || AppOrigin.marketplace:
      if (app.origin == AppOrigin.shared) parts.add(tr('Shared'));
      // "Listed by Raft" stands in for a publisher only.
      if (app.publisherName case final publisher?) {
        parts.add(
          raftFormat(context, 'By {publisher}', {'publisher': publisher}),
        );
      } else if (app.listedByRaft) {
        parts.add(tr('Listed by Raft'));
      }
  }
  if (reach) {
    switch (app.reach) {
      case AppReach.tenPlus:
        parts.add(tr('10+ servers'));
      case AppReach.hundredPlus:
        parts.add(tr('100+ servers'));
      case AppReach.thousandPlus:
        parts.add(tr('1k+ servers'));
      case null:
        break;
    }
  }
  return parts;
}

/// What a card says for a state that needs someone, and its step.
({String status, String action})? _attention(
  BuildContext context,
  AppCardState state,
) {
  String tr(String text) => raftText(context, text);
  return switch (state) {
    AppCardState.normal => null,
    AppCardState.updateNeedsApproval => (
      status: tr('Update needs your approval'),
      action: tr('Review'),
    ),
    AppCardState.signInExpired => (
      status: tr('Signed out'),
      action: tr('Sign in'),
    ),
    AppCardState.cannotConnect => (
      status: tr('Can’t connect'),
      action: tr('View'),
    ),
  };
}

/// Yours' Source filter label of [origin] (null: every source).
String appsOriginLabel(BuildContext context, AppOrigin? origin) =>
    switch (origin) {
      null => raftText(context, 'All'),
      AppOrigin.internal => raftText(context, 'Built in-house'),
      AppOrigin.shared => raftText(context, 'Shared'),
      AppOrigin.marketplace => raftTextZh(context, 'Marketplace', '应用市场'),
      AppOrigin.url => raftText(context, 'Custom MCP'),
    };

/// One App under Yours. [onOpen] is what its card opens for this viewer
/// (null: nothing); [onAction] the state's step, for App managers;
/// [selected] while its details are open beside the list. [creatorName]: who
/// made an App built here, for its source line (Web `makerName`); null names
/// no one.
RaftAppCard yoursAppCard(
  BuildContext context,
  YoursApp entry, {
  required VoidCallback? onOpen,
  required VoidCallback? onAction,
  String? creatorName,
  bool selected = false,
}) {
  final view = entry.view;
  final attention = _attention(context, view.state);
  return RaftAppCard(
    key: ValueKey('connected-app-item-${view.appId}'),
    name: view.name,
    initials: integrationInitials(view.name),
    logoUrl: view.logoUrl,
    description: view.description,
    official: view.official,
    source: appCardSourceParts(
      context,
      view,
      creatorName: creatorName,
    ).join(' · '),
    status: attention?.status,
    actionLabel: attention?.action,
    onAction: onOpen == null ? null : onAction,
    onOpen: onOpen,
    selected: selected,
  );
}

/// One listing under Discover, or one recommended App: Add while this
/// Server hasn't added it, for the people who add Apps; Added once it has.
RaftAppCard discoverAppCard(
  BuildContext context,
  AppView view, {
  required Key key,
  required VoidCallback onOpen,
  VoidCallback? onAdd,
  bool adding = false,
  bool addDisabled = false,
  String? addError,
  bool selected = false,
}) => RaftAppCard(
  key: key,
  variant: RaftAppCardVariant.discover,
  name: view.name,
  initials: integrationInitials(view.name),
  logoUrl: view.logoUrl,
  description: view.description,
  official: view.official,
  source: appCardSourceParts(context, view).join(' · '),
  added: view.added,
  onAdd: onAdd,
  adding: adding,
  addDisabled: addDisabled,
  addError: addError,
  onOpen: onOpen,
  selected: selected,
);
