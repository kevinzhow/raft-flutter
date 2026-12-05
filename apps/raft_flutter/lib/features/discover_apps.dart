// Discover's connected services (Web 1.45 useDiscoverDetail.ts and
// DiscoverServiceDetail.tsx): one Add at a time, and a listing's details
// before this Server has it (or for a viewer who can't open its editor).
import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import 'app_cards.dart';
import 'app_view.dart';
import 'integrations_views.dart'
    show
        integrationCategoryDisplay,
        integrationCategoryLabel,
        integrationDomain,
        integrationInitials;
import 'management_support.dart' show managementLaunch;

/// A connected service's Add: one runs at a time ([addingId]), and a failure
/// shows where its Add was pressed, under the card or in the details, never
/// in the page's banner.
class DiscoverServiceAdds extends ChangeNotifier {
  String? _adding;
  ({String listingId, bool fromCard, String message})? _failure;

  /// Moves on [clear] and [dispose]: an Add still running from before
  /// changes nothing when it ends.
  int _generation = 0;

  /// The listing whose Add is running; every other Add waits.
  String? get addingId => _adding;

  String? cardError(String listingId) => switch (_failure) {
    (listingId: final id, fromCard: true, :final message)
        when id == listingId =>
      message,
    _ => null,
  };

  String? detailError(String listingId) => switch (_failure) {
    (listingId: final id, fromCard: false, :final message)
        when id == listingId =>
      message,
    _ => null,
  };

  /// Runs [add] (null once the service is made, else what failed) unless
  /// another Add runs; true once it is made.
  Future<bool> run(
    String listingId, {
    required bool fromCard,
    required Future<String?> Function() add,
  }) async {
    if (_adding != null) return false;
    final generation = _generation;
    _adding = listingId;
    _failure = null;
    notifyListeners();
    String? message;
    try {
      message = await add();
    } finally {
      if (generation == _generation) _adding = null;
    }
    if (generation != _generation) return message == null;
    _failure = message == null
        ? null
        : (listingId: listingId, fromCard: fromCard, message: message);
    notifyListeners();
    return message == null;
  }

  /// The details closed: their failure goes with them.
  void closeDetail() {
    if (_failure?.fromCard != false) return;
    _failure = null;
    notifyListeners();
  }

  /// Another Server: its Adds are not this one's.
  void clear() {
    _generation++;
    _adding = null;
    _failure = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _generation++;
    super.dispose();
  }
}

/// The head of a connected service's listing: its name, who makes it ("By
/// Notion", else "Listed by Raft") and, for the people who add Apps while it
/// isn't added, Add at the top right.
RaftConnectedAppDetailHead discoverServiceHead(
  BuildContext context,
  Map<String, dynamic> listing,
  AppView view, {
  required bool adding,
  VoidCallback? onAdd,
}) {
  String tr(String text) => raftText(context, text);
  final source = appCardSourceParts(context, view, reach: false).join(' · ');
  return RaftConnectedAppDetailHead(
    name: view.name,
    initials: integrationInitials(view.name),
    logoUrl: view.logoUrl,
    byline: source,
    actions: [
      if (onAdd != null && listing['installed'] != true)
        RaftButton(
          key: const ValueKey('apps-discover-detail-add'),
          label: adding ? tr('Adding…') : tr('Add'),
          semanticLabel: '${adding ? tr('Adding…') : tr('Add')} ${view.name}',
          uiVariant: RaftButtonVariant.accent,
          uiSize: RaftButtonSize.md,
          disabled: adding,
          onPressed: adding ? null : onAdd,
        ),
    ],
  );
}

/// The listing's body: its description and its Information. No Tools (the
/// service lists them only once someone signs in) and no "Try it".
List<Widget> discoverServiceSections(
  BuildContext context,
  Map<String, dynamic> listing, {
  String? error,
}) {
  final description = (listing['description'] as String?)?.trim() ?? '';
  final publisher = listing['publisherName'] as String?;
  final homepage = (listing['homepageUrl'] as String?)?.trim() ?? '';
  return [
    if (error != null)
      RaftBanner(
        key: const ValueKey('apps-discover-detail-error'),
        description: raftText(context, error),
        size: RaftBannerRecipeSize.sm,
      ),
    if (description.isNotEmpty)
      RaftConnectedAppDetailSection(
        title: 'About',
        child: RaftConnectedAppParagraph(description),
      ),
    RaftConnectedAppDetailSection(
      title: 'Information',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (publisher != null)
            RaftConnectedAppDetailRow(
              first: true,
              label: 'Developer',
              child: Text(publisher),
            ),
          RaftConnectedAppDetailRow(
            first: publisher == null,
            label: 'Listed by',
            child: const Text('Raft'),
          ),
          if (homepage.isNotEmpty)
            RaftConnectedAppDetailRow(
              label: 'Website',
              child: RaftConnectedAppUrlLink(
                url: homepage,
                label: integrationDomain(homepage),
                onOpen: () => managementLaunch(homepage),
              ),
            ),
          RaftConnectedAppDetailRow(
            label: 'Category',
            child: Text(
              raftText(
                context,
                integrationCategoryDisplay(
                  integrationCategoryLabel(listing['category'] as String?),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  ];
}

/// The listing's details in their dialog.
class DiscoverServiceDetail extends StatelessWidget {
  const DiscoverServiceDetail({
    super.key,
    required this.listing,
    required this.view,
    required this.adding,
    required this.onClose,
    this.error,
    this.onAdd,
  });

  final Map<String, dynamic> listing;
  final AppView view;
  final bool adding;
  final String? error;

  /// Leave it out for a viewer who can't add Apps.
  final VoidCallback? onAdd;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => RaftConnectedAppDetailCard(
    key: const ValueKey('apps-discover-service-detail'),
    head: discoverServiceHead(
      context,
      listing,
      view,
      adding: adding,
      onAdd: onAdd,
    ),
    closeLabel: raftText(context, 'Close app detail'),
    onClose: onClose,
    sections: discoverServiceSections(context, listing, error: error),
  );
}
